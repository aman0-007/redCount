import {readFileSync} from "node:fs";
import type {z} from "zod";
import {expect, it} from "vitest";
import * as functions from "../../src/index.js";
import * as schemas from "../../src/shared/schemas.js";

// Written by frontend/test/backend_contract_test.dart.
const payloads = JSON.parse(
  readFileSync(
    new URL("../fixtures/app-payloads.json", import.meta.url), "utf8",
  ),
) as Record<string, unknown>;

const schemaFor: Record<keyof typeof functions, z.ZodType> = {
  registerDonor: schemas.registerDonorSchema,
  updateDonorLocation: schemas.updateDonorLocationSchema,
  submitEligibility: schemas.submitEligibilitySchema,
  registerHospital: schemas.registerHospitalSchema,
  createCamp: schemas.createCampSchema,
  closeCamp: schemas.campSchema,
  applyToCamp: schemas.applyToCampSchema,
  addWalkInDonor: schemas.addWalkInDonorSchema,
  screenDonor: schemas.screenDonorSchema,
  createRequest: schemas.createRequestSchema,
  cancelRequest: schemas.requestSchema,
  acceptRequest: schemas.requestSchema,
  confirmDonation: schemas.confirmDonationSchema,
};

it("covers every deployed function", () => {
  expect(Object.keys(payloads).sort()).toEqual(Object.keys(functions).sort());
});

it.each(Object.entries(schemaFor))("accepts the app's %s call", (name, schema) => {
  expect(schema.safeParse(payloads[name]).error).toBeUndefined();
});
