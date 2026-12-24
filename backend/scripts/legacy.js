import {GeoPoint, Timestamp} from "firebase-admin/firestore";

const DAY_MS = 24 * 60 * 60 * 1000;

function isIsoDate(value) {
  const date = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(date.getTime()) &&
    date.toISOString().slice(0, 10) === value;
}

/** Old dates were typed as d/M/yyyy. Returns null when unusable. */
export function legacyDateToIso(value) {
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
export function legacyStart(date, startTime) {
  const midnight = date.toMillis();
  const timeOfDay =
    (((startTime.toMillis() - midnight) % DAY_MS) + DAY_MS) % DAY_MS;
  return Timestamp.fromMillis(midnight + timeOfDay);
}

function legacyPoint(value) {
  if (value instanceof GeoPoint) return value;
  const map = value;
  return typeof map?.latitude === "number" && typeof map.longitude === "number"
    ? new GeoPoint(map.latitude, map.longitude)
    : null;
}

/** About one kilometre: enough to sort by distance, not to find a home. */
function approximate(point) {
  return {
    latitude: Math.round(point.latitude * 100) / 100,
    longitude: Math.round(point.longitude * 100) / 100,
  };
}

/**
 * Reads the old collections and works out the new documents. Changes nothing.
 * Documents that already exist in the new layout are left alone, so running
 * the migration again never overwrites newer data.
 */
export async function planMigration(db) {
  const writes = [];
  const skipped = [];

  const isNew = async (path) =>
    !(await db.doc(path).get()).exists;

  for (const user of (await db.collection("users").get()).docs) {
    const data = user.data();
    const birthDate = legacyDateToIso(data.dob);
    if (!data.name || !data.BloodGroup || !birthDate) {
      skipped.push(`users/${user.id}: missing name, blood group or birth date`);
      continue;
    }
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
      },
    });
    if (location) {
      writes.push({
        path: `donorDirectory/${user.id}`,
        data: {
          name: data.name,
          bloodGroup: data.BloodGroup,
          ...approximate(location),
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
        (camp.donors ?? {}),
      );
      for (const [donorId, donor] of donors) {
        const birthDate = legacyDateToIso(donor.dob);
        if (!birthDate) {
          skipped.push(`${session.ref.path} donor ${donorId}: bad birth date`);
          continue;
        }
        const accepted = donor.status === "accepted";
        writes.push({
          path: `${campPath}/applicants/${donorId}`,
          data: {
            donorId,
            name: donor.name ?? "",
            email: donor.email ?? "",
            phone: donor.phone ?? "",
            birthDate,
            gender: donor.gender ?? "Other",
            bloodGroup: donor.bloodGroup ?? "",
            status: accepted ? "accepted" : "pending",
            appliedAt: session.updateTime,
            // Kept as recorded: old answers were never used to reject anyone.
            ...(donor.questions ? {legacyAnswers: donor.questions} : {}),
            ...(donor.additionalDetails ? {details: {
              vesAutonomous: donor.additionalDetails.vesascAutonomous ?? "",
              bdcSource: donor.additionalDetails.bdcSource ?? "",
              reference: donor.additionalDetails.reference ?? "",
            }} : {}),
          },
        });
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
      (data.donors ?? {}),
    );
    const solved = data.solved === "Yes";
    writes.push({
      path,
      data: {
        requesterId: data.userId,
        bloodGroup: data.selectedBloodGroup,
        units: data.numberOfUnits ?? 1,
        unitsReceived: solved ? 1 : 0,
        ...approximate(location),
        requiredBy,
        status: solved ? "fulfilled" : "open",
        acceptedBy: donors.map(([donorId]) => donorId),
        createdAt: old.createTime,
      },
    });
    writes.push({
      path: `${path}/private/contact`,
      data: {
        patientName: data.patientName || "Unknown",
        gender: data.gender || "Other",
        mobile: data.mobile ?? "",
        address: data.address ?? "",
        location,
      },
    });
    for (const [donorId, donor] of donors) {
      const donated = solved && data.solvedBy === donorId;
      writes.push({
        path: `${path}/responses/${donorId}`,
        data: {
          donorId,
          name: donor.name ?? "",
          phone: donor.phone ?? "",
          gender: donor.gender ?? "Other",
          bloodGroup: donor.bloodGroup ?? "",
          status: donated ? "donated" : "accepted",
          acceptedAt: old.updateTime,
        },
      });
    }
  }

  return {writes, skipped};
}

export async function applyMigration(db, plan) {
  const writer = db.bulkWriter();
  const pending = plan.writes.map(({path, data}) =>
    writer.set(db.doc(path), data));
  await writer.close();
  await Promise.all(pending);
}
