import {
  type DocumentData,
  type Firestore,
  GeoPoint,
  Timestamp,
} from "firebase-admin/firestore";
import {campDonationId} from "../config/collections.js";
import {isIsoDate} from "../domain/dates.js";

const DAY_MS = 24 * 60 * 60 * 1000;

/** Old dates were typed as d/M/yyyy. Returns null when unusable. */
export function legacyDateToIso(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const match = /^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec(value.trim());
  if (!match) return null;
  const [, day, month, year] = match;
  const iso = `${year}-${month.padStart(2, "0")}-${day.padStart(2, "0")}`;
  return isIsoDate(iso) ? iso : null;
}

/**
 * Old camps stored the start time on the day they were created, and the camp
 * date separately as local midnight. This joins the two.
 */
export function legacyStart(date: Timestamp, startTime: Timestamp): Timestamp {
  const midnight = date.toMillis();
  const timeOfDay =
    (((startTime.toMillis() - midnight) % DAY_MS) + DAY_MS) % DAY_MS;
  return Timestamp.fromMillis(midnight + timeOfDay);
}

function legacyPoint(value: unknown): GeoPoint | null {
  if (value instanceof GeoPoint) return value;
  const map = value as {latitude?: unknown; longitude?: unknown} | null;
  return typeof map?.latitude === "number" && typeof map.longitude === "number"
    ? new GeoPoint(map.latitude, map.longitude)
    : null;
}

export interface PlannedWrite {
  path: string;
  data: DocumentData;
}

export interface MigrationPlan {
  writes: PlannedWrite[];
  skipped: string[];
}

/**
 * Reads the old collections and works out the new documents. Changes nothing.
 * Documents that already exist in the new layout are left alone, so running
 * the migration again never overwrites newer data.
 */
export async function planMigration(db: Firestore): Promise<MigrationPlan> {
  const writes: PlannedWrite[] = [];
  const skipped: string[] = [];
  const donorIds = new Set<string>();

  const isNew = async (path: string) =>
    !(await db.doc(path).get()).exists;

  for (const user of (await db.collection("users").get()).docs) {
    const data = user.data();
    const birthDate = legacyDateToIso(data.dob);
    if (!data.name || !data.BloodGroup || !birthDate) {
      skipped.push(`users/${user.id}: missing name, blood group or birth date`);
      continue;
    }
    donorIds.add(user.id);
    // donors/{uid} may exist as an empty marker from the old app.
    if ((await db.doc(`donors/${user.id}`).get()).get("name")) continue;
    const location = legacyPoint(data.currentPosition);
    writes.push({
      path: `donors/${user.id}`,
      data: {
        name: data.name,
        email: data.email ?? "",
        phone: data.phone ?? "",
        birthDate,
        gender: ["Male", "Female"].includes(data.gender) ? data.gender : "Other",
        bloodGroup: data.BloodGroup,
        location,
        address: data["full address"] ?? "",
        // The old quiz stored wrong results, so everyone must retake it.
        eligibility: "pending",
        livesSaved: data.lifeSaved ?? 0,
        lastDonationAt: data.lastDonationDate ?? null,
      },
    });
    if (location) {
      writes.push({
        path: `donorDirectory/${user.id}`,
        data: {
          name: data.name,
          bloodGroup: data.BloodGroup,
          latitude: Math.round(location.latitude * 100) / 100,
          longitude: Math.round(location.longitude * 100) / 100,
        },
      });
    }
  }

  for (const hospital of (await db.collection("hospital").get()).docs) {
    const data = hospital.data();
    const location = legacyPoint(data.currentPosition);
    if (!data.name || !location) {
      skipped.push(`hospital/${hospital.id}: missing name or location`);
      continue;
    }
    if (await isNew(`hospitals/${hospital.id}`)) {
      writes.push({
        path: `hospitals/${hospital.id}`,
        data: {
          name: data.name,
          email: data.email ?? "",
          address: data["full address"] ?? "",
          location,
          // Nobody was verified before, so existing hospitals need approval too.
          status: "pending",
        },
      });
    }
    const sessions = await hospital.ref.collection("sessions").get();
    for (const session of sessions.docs) {
      const camp = session.data();
      const campLocation = legacyPoint(camp.currentPosition);
      const campPath = `hospitals/${hospital.id}/camps/${session.id}`;
      if (!campLocation || !camp.date || !camp.startTime) {
        skipped.push(`${session.ref.path}: missing location, date or time`);
        continue;
      }
      if (!(await isNew(campPath))) continue;
      writes.push({
        path: campPath,
        data: {
          name: camp.name ?? session.id,
          hospitalId: hospital.id,
          hospitalName: data.name,
          email: camp.email ?? "",
          contact: camp.contact ?? "",
          address: camp.selectedAddress ?? "",
          landmark: camp.landmark ?? "",
          location: campLocation,
          startsAt: legacyStart(camp.date, camp.startTime),
          status: camp.status === "on" ? "open" : "closed",
        },
      });
      const donors = Object.entries(
        (camp.donors ?? {}) as Record<string, DocumentData>,
      );
      for (const [donorId, donor] of donors) {
        const birthDate = legacyDateToIso(donor.dob);
        if (!birthDate) {
          skipped.push(`${session.ref.path} donor ${donorId}: bad birth date`);
          continue;
        }
        const accepted = donor.status === "accepted";
        const updatedAt = session.updateTime;
        writes.push({
          path: `${campPath}/applicants/${donorId}`,
          data: {
            name: donor.name ?? "",
            email: donor.email ?? "",
            phone: donor.phone ?? "",
            birthDate,
            gender: donor.gender ?? "Other",
            bloodGroup: donor.bloodGroup ?? "",
            status: accepted ? "accepted" : "pending",
            appliedAt: updatedAt,
            // Kept as recorded: old answers were never used to reject anyone.
            ...(donor.questions ? {legacyAnswers: donor.questions} : {}),
            ...(donor.additionalDetails ? {details: {
              vesAutonomous: donor.additionalDetails.vesascAutonomous ?? "",
              bdcSource: donor.additionalDetails.bdcSource ?? "",
              reference: donor.additionalDetails.reference ?? "",
            }} : {}),
          },
        });
        if (donorIds.has(donorId)) {
          const key = campDonationId(hospital.id, session.id);
          writes.push({
            path: `donors/${donorId}/donations/${key}`,
            data: {
              type: "camp",
              title: camp.name ?? session.id,
              status: accepted ? "donated" : "pending",
              updatedAt,
            },
          });
        }
      }
    }
  }

  for (const old of (await db.collection("notifications").get()).docs) {
    const data = old.data();
    const location = legacyPoint(data.currentPosition);
    const requiredBy = legacyDateToIso(data.date);
    if (!data.userId || !data.selectedBloodGroup || !location || !requiredBy) {
      skipped.push(`notifications/${old.id}: incomplete request`);
      continue;
    }
    const path = `bloodRequests/${old.id}`;
    if (!(await isNew(path))) continue;
    const donors = Object.entries(
      (data.donors ?? {}) as Record<string, DocumentData>,
    );
    const solved = data.solved === "Yes";
    writes.push({
      path,
      data: {
        requesterId: data.userId,
        patientName: data.patientName || "Unknown",
        gender: data.gender || "Other",
        bloodGroup: data.selectedBloodGroup,
        units: data.numberOfUnits ?? 1,
        unitsReceived: solved ? 1 : 0,
        address: data.address ?? "",
        location,
        requiredBy,
        status: solved ? "fulfilled" : "open",
        acceptedBy: donors.map(([donorId]) => donorId),
        createdAt: old.createTime,
      },
    });
    writes.push({
      path: `${path}/private/contact`,
      data: {mobile: data.mobile ?? ""},
    });
    for (const [donorId, donor] of donors) {
      const donated = solved && data.solvedBy === donorId;
      writes.push({
        path: `${path}/donors/${donorId}`,
        data: {
          name: donor.name ?? "",
          phone: donor.phone ?? "",
          gender: donor.gender ?? "Other",
          bloodGroup: donor.bloodGroup ?? "",
          status: donated ? "donated" : "accepted",
          acceptedAt: old.updateTime,
        },
      });
      if (donated && donorIds.has(donorId)) {
        writes.push({
          path: `donors/${donorId}/donations/${old.id}`,
          data: {
            type: "request",
            title: `Donation for ${data.patientName || "a patient"}`,
            status: "donated",
            updatedAt: old.updateTime,
          },
        });
      }
    }
  }

  return {writes, skipped};
}

export async function applyMigration(
  db: Firestore,
  plan: MigrationPlan,
): Promise<void> {
  const writer = db.bulkWriter();
  const pending = plan.writes.map(({path, data}) =>
    writer.set(db.doc(path), data));
  await writer.close();
  await Promise.all(pending);
}
