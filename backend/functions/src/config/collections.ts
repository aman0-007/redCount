import {db} from "./firebase.js";

/** Every Firestore path used by the backend is defined here. */
export const donorRef = (uid: string) => db.collection("donors").doc(uid);

/** Public, contact-free listing used by donor search. */
export const directoryRef = (uid: string) =>
  db.collection("donorDirectory").doc(uid);

/** A donor's own history of camp applications and donations. */
export const donationRef = (uid: string, donationId: string) =>
  donorRef(uid).collection("donations").doc(donationId);

export const hospitalRef = (uid: string) => db.collection("hospitals").doc(uid);

export const campsRef = (hospitalId: string) =>
  hospitalRef(hospitalId).collection("camps");

export const applicantRef = (
  hospitalId: string,
  campId: string,
  donorId: string,
) => campsRef(hospitalId).doc(campId).collection("applicants").doc(donorId);

export const requestsRef = () => db.collection("bloodRequests");

/** Patient contact number, readable only by the requester and accepted donors. */
export const requestContactRef = (requestId: string) =>
  requestsRef().doc(requestId).collection("private").doc("contact");

export const requestDonorRef = (requestId: string, donorId: string) =>
  requestsRef().doc(requestId).collection("donors").doc(donorId);

/** Camp ids are only unique within a hospital, so the hospital id is included. */
export const campDonationId = (hospitalId: string, campId: string) =>
  `${hospitalId}_${campId}`;
