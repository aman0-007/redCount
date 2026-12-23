import {z} from "zod";
import {earliestAllowedToday, isIsoDate, toIsoDate} from "../domain/dates.js";
import {BLOOD_GROUPS, GENDERS} from "../domain/types.js";

const text = (max: number) => z.string().trim().min(1).max(max);
const id = z.string().min(1).max(200).refine((value) => !value.includes("/"));
const phone = z.string().trim().regex(/^\+?[0-9][0-9 -]{6,16}$/);
const isoDate = z.string().refine(isIsoDate, "Use a valid YYYY-MM-DD date");
const location = z.strictObject({
  latitude: z.number().min(-90).max(90),
  longitude: z.number().min(-180).max(180),
});

const person = {
  name: text(100),
  phone,
  birthDate: isoDate.refine(
    (value) => value >= "1900-01-01" && value <= toIsoDate(new Date()),
    "Birth date is out of range",
  ),
  gender: z.enum(GENDERS),
  bloodGroup: z.enum(BLOOD_GROUPS),
};

export const registerDonorSchema = z.strictObject({
  ...person,
  location,
  address: text(500),
});

export const updateDonorLocationSchema = z.strictObject({
  location,
  address: text(500),
});

export const registerHospitalSchema = z.strictObject({
  name: text(150),
  location,
  address: text(500),
});

export const submitEligibilitySchema = z.strictObject({
  underweight: z.boolean(),
  hasListedCondition: z.boolean(),
  recentTattoo: z.boolean(),
  recentImmunisation: z.boolean(),
});

export const createCampSchema = z.strictObject({
  name: text(150),
  email: z.email().max(254),
  contact: phone,
  location,
  address: text(500),
  landmark: z.string().trim().max(200).default(""),
  startsAt: z.iso.datetime({offset: true}),
});

export const campSchema = z.strictObject({campId: id});

export const applyToCampSchema = z.strictObject({hospitalId: id, campId: id});

export const addWalkInDonorSchema = z.strictObject({
  ...person,
  campId: id,
  email: z.email().max(254),
});

export const screenDonorSchema = z.strictObject({
  campId: id,
  donorId: id,
  reviewConfirmed: z.boolean().default(false),
  answers: z.strictObject({
    hasDiabetes: z.boolean(),
    heartOrLungProblems: z.boolean(),
    recentCovid19: z.boolean(),
    hivPositive: z.boolean(),
    hadCancer: z.boolean(),
    recentVaccination: z.boolean(),
  }),
  details: z.strictObject({
    vesAutonomous: z.string().trim().max(200).default(""),
    bdcSource: z.string().trim().max(200).default(""),
    reference: z.string().trim().max(200).default(""),
  }),
});

export const createRequestSchema = z.strictObject({
  patientName: text(100),
  mobile: phone,
  gender: z.enum(GENDERS),
  bloodGroup: z.enum(BLOOD_GROUPS),
  units: z.number().int().min(1).max(7),
  location,
  address: text(500),
  requiredBy: isoDate.refine(
    (value) => value >= earliestAllowedToday(),
    "The date has already passed",
  ),
});

export const requestSchema = z.strictObject({requestId: id});

export const confirmDonationSchema = z.strictObject({
  requestId: id,
  donorId: id,
});
