const ISO_DATE = /^\d{4}-\d{2}-\d{2}$/;

export function toIsoDate(date: Date): string {
  return date.toISOString().slice(0, 10);
}

/** True for a real calendar date in YYYY-MM-DD form (rejects 2024-02-31). */
export function isIsoDate(value: string): boolean {
  if (!ISO_DATE.test(value)) return false;
  const date = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(date.getTime()) && toIsoDate(date) === value;
}

/** Yesterday in UTC, so callers in any time zone may still pick "today". */
export function earliestAllowedToday(now = new Date()): string {
  return toIsoDate(new Date(now.getTime() - 24 * 60 * 60 * 1000));
}
