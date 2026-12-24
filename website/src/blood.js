/**
 * The same rules as frontend/lib/core/medical/medical_policy.dart and the
 * questions of eligibility_page.dart. test/blood.test.js compares them.
 */
export const groups = ["O-", "O+", "A-", "A+", "B-", "B+", "AB-", "AB+"];

/** Whether red cells from `donor` suit `patient`. */
export function canGiveTo(donor, patient) {
  const type = (group) => group.slice(0, -1);
  const sameOrNoRhesus = donor.endsWith("-") || patient.endsWith("+");
  const noForeignAntigen =
    type(donor) === "O" || type(patient).includes(type(donor));
  return sameOrNoRhesus && noForeignAntigen;
}

export const receivers = (donor) => groups.filter((g) => canGiveTo(donor, g));
export const givers = (patient) => groups.filter((g) => canGiveTo(g, patient));

/** With a real minus sign, which is easier to read. */
export const label = (group) => group.replace("-", "−");

export const questions = [
  {text: "Is your weight less than 45 kg?"},
  {
    text: "Are you suffering from any of the below?",
    items: ["Transmittable disease", "Asthma", "Cardiac arrest", "Hypertension",
      "Blood pressure", "Diabetes", "Cancer"],
  },
  {text: "Have you had a tattoo in the last 6 months?"},
  {text: "Have you had an immunisation in the past month?"},
];

export const waitingDays = (gender) => gender === "Male" ? 90 : 120;

/** Both dates are YYYY-MM-DD. */
export function nextDonation(last, gender) {
  const date = new Date(`${last}T00:00:00Z`);
  date.setUTCDate(date.getUTCDate() + waitingDays(gender));
  return date.toISOString().slice(0, 10);
}
