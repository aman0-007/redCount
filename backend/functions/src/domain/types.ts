import type {GeoPoint, Timestamp} from "firebase-admin/firestore";

export const BLOOD_GROUPS = [
  "A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-",
] as const;
export const GENDERS = ["Male", "Female", "Other"] as const;

export type BloodGroup = (typeof BLOOD_GROUPS)[number];
export type Gender = (typeof GENDERS)[number];
export type Eligibility = "pending" | "eligible" | "notEligible";

export interface Donor {
  name: string;
  email: string;
  phone: string;
  /** ISO calendar date, YYYY-MM-DD. */
  birthDate: string;
  gender: Gender;
  bloodGroup: BloodGroup;
  location: GeoPoint | null;
  address: string;
  eligibility: Eligibility;
  livesSaved: number;
  lastDonationAt: Timestamp | null;
}

export interface Hospital {
  name: string;
  email: string;
  address: string;
  location: GeoPoint;
  status: "pending" | "approved" | "rejected";
}

export interface Camp {
  name: string;
  hospitalId: string;
  hospitalName: string;
  email: string;
  contact: string;
  address: string;
  landmark: string;
  location: GeoPoint;
  startsAt: Timestamp;
  status: "open" | "closed";
}

export interface BloodRequest {
  requesterId: string;
  patientName: string;
  gender: Gender;
  bloodGroup: BloodGroup;
  units: number;
  unitsReceived: number;
  address: string;
  location: GeoPoint;
  /** ISO calendar date, YYYY-MM-DD. */
  requiredBy: string;
  status: "open" | "fulfilled" | "cancelled";
  acceptedBy: string[];
}
