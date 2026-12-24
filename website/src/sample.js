/** Everything here is made up. */
export const requests = [
  {id: 1, group: "B+", units: 3, got: 1, days: 1, km: 1.3, name: "Kabir Shah", place: "Ward 3, City Care Hospital"},
  {id: 2, group: "O-", units: 2, got: 0, days: 2, km: 2.3, name: "Tara Menon", place: "Ward 7, Lifeline Hospital"},
  {id: 3, group: "A+", units: 4, got: 2, days: 4, km: 5.6, name: "Joseph Dias", place: "ICU, Green Park Hospital"},
  {id: 4, group: "AB-", units: 1, got: 0, days: 1, km: 3.1, name: "Zoya Ali", place: "Ward 1, City Care Hospital"},
  {id: 5, group: "O+", units: 2, got: 1, days: 3, km: 4.4, name: "Dev Kulkarni", place: "Ward 9, Harbour Clinic"},
  {id: 6, group: "AB+", units: 3, got: 0, days: 5, km: 6.0, name: "Leela Iyer", place: "Ward 2, Green Park Hospital"},
];

export const donors = [
  {name: "Meera Nair", group: "A+", km: 1.3},
  {name: "Rohan Desai", group: "O-", km: 2.3},
  {name: "Farhan Khan", group: "B+", km: 4.0},
  {name: "Maria Lobo", group: "A-", km: 4.8},
  {name: "Vikram Rao", group: "O+", km: 5.7},
  {name: "Sneha Joshi", group: "AB+", km: 6.3},
  {name: "Imran Shaikh", group: "B-", km: 7.1},
  {name: "Anita Gomes", group: "AB-", km: 8.5},
];

export const places = [
  {kind: "bank", name: "City Care Hospital", text: "Station Road, Chembur", at: [72.898, 19.058]},
  {kind: "bank", name: "Lifeline Blood Bank", text: "Main Road, Sion", at: [72.864, 19.040]},
  {kind: "bank", name: "Harbour Clinic", text: "Hill Road, Bandra", at: [72.835, 19.055]},
  {kind: "bank", name: "Green Park Hospital", text: "Lake Road, Ghatkopar", at: [72.908, 19.086]},
  {kind: "camp", name: "New Year Blood Drive", text: "Community hall, Chembur", at: [72.905, 19.049]},
  {kind: "camp", name: "College Donation Day", text: "Main auditorium, Matunga", at: [72.852, 19.028]},
  {kind: "camp", name: "Sunday Donation Camp", text: "Garden pavilion, Kurla", at: [72.882, 19.069]},
];

/** Where the visitor is on the sample map. */
export const here = [72.8875, 19.0522];
