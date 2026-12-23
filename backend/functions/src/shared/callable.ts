import {HttpsError, onCall} from "firebase-functions/https";
import {z} from "zod";

export interface Caller {
  uid: string;
  email: string;
}

/**
 * Wraps a use case as a callable function: requires sign-in, validates the
 * payload, then passes plain values on. Use cases never see HTTP details.
 */
export function callable<S extends z.ZodType, R>(
  schema: S,
  useCase: (caller: Caller, input: z.output<S>) => Promise<R>,
) {
  return onCall(async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Please sign in first.");
    }
    const parsed = schema.safeParse(request.data);
    if (!parsed.success) {
      const fields = parsed.error.issues.map((issue) => issue.path.join("."));
      throw new HttpsError(
        "invalid-argument",
        `Please check: ${[...new Set(fields)].filter(Boolean).join(", ") || "input"}.`,
      );
    }
    return useCase(
      {uid: request.auth.uid, email: request.auth.token.email ?? ""},
      parsed.data,
    );
  });
}

export const fail = (
  code: "already-exists" | "failed-precondition" | "not-found" |
    "permission-denied",
  message: string,
): never => {
  throw new HttpsError(code, message);
};
