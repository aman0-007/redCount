import {setGlobalOptions} from "firebase-functions";
import {callable} from "./shared/callable.js";
import * as schemas from "./shared/schemas.js";
import * as camps from "./modules/camps.js";
import * as donors from "./modules/donors.js";
import * as hospitals from "./modules/hospitals.js";
import * as requests from "./modules/requests.js";

setGlobalOptions({region: "us-central1", maxInstances: 10});

// Donors
export const registerDonor =
  callable(schemas.registerDonorSchema, donors.registerDonor);
export const updateDonorLocation =
  callable(schemas.updateDonorLocationSchema, donors.updateDonorLocation);
export const submitEligibility =
  callable(schemas.submitEligibilitySchema, donors.submitEligibility);

// Hospitals
export const registerHospital =
  callable(schemas.registerHospitalSchema, hospitals.registerHospital);

// Camps
export const createCamp = callable(schemas.createCampSchema, camps.createCamp);
export const closeCamp = callable(schemas.campSchema, camps.closeCamp);
export const applyToCamp =
  callable(schemas.applyToCampSchema, camps.applyToCamp);
export const addWalkInDonor =
  callable(schemas.addWalkInDonorSchema, camps.addWalkInDonor);
export const screenDonor =
  callable(schemas.screenDonorSchema, camps.screenDonor);

// Blood requests
export const createRequest =
  callable(schemas.createRequestSchema, requests.createRequest);
export const cancelRequest =
  callable(schemas.requestSchema, requests.cancelRequest);
export const acceptRequest =
  callable(schemas.requestSchema, requests.acceptRequest);
export const confirmDonation =
  callable(schemas.confirmDonationSchema, requests.confirmDonation);
