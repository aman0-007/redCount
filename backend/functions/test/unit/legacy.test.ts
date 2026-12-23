import {Timestamp} from "firebase-admin/firestore";
import {expect, it} from "vitest";
import {isIsoDate} from "../../src/domain/dates.js";
import {legacyDateToIso, legacyStart} from "../../src/shared/legacy.js";

it("rejects dates that do not exist", () => {
  expect(isIsoDate("2024-02-29")).toBe(true);
  expect(isIsoDate("2024-02-31")).toBe(false);
  expect(isIsoDate("29/02/2024")).toBe(false);
});

it("converts old d/M/yyyy dates", () => {
  expect(legacyDateToIso("5/3/2001")).toBe("2001-03-05");
  expect(legacyDateToIso("31/2/2001")).toBeNull();
  expect(legacyDateToIso("")).toBeNull();
});

it("joins a camp's date with a start time stored on another day", () => {
  const start = legacyStart(
    Timestamp.fromDate(new Date("2024-10-20T00:00:00+05:30")),
    Timestamp.fromDate(new Date("2024-09-01T09:30:00+05:30")),
  );
  expect(start.toDate()).toEqual(new Date("2024-10-20T09:30:00+05:30"));
});
