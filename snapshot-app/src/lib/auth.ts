import { timingSafeEqual } from "node:crypto";

function equal(left: string, right: string): boolean {
  const a = Buffer.from(left);
  const b = Buffer.from(right);
  if (a.length !== b.length) return false;
  return timingSafeEqual(a, b);
}

function configured(name: "BANKING_READ" | "BANKING_WRITE", localFallback: string): string {
  const value = process.env[name]?.trim() ?? "";
  if (value) return value;
  // This VM never receives published secret values. Local runs use a stand-in
  // so the snapshot routes can be exercised without the hosted keys.
  const published = (process.env.CURSOR_APP_ID?.trim() ?? "") !== "";
  return published ? "" : localFallback;
}

export function requireRead(request: Request): Response | null {
  const expected = configured("BANKING_READ", "local-read");
  if (!expected) {
    return Response.json({ error: "Snapshot read key is not configured." }, { status: 503 });
  }
  // x-cursor-app-token is reserved for the Grok Build API key on private apps.
  // Do not read that header here.
  const provided = request.headers.get("x-banking-read-token")?.trim() ?? "";
  if (!equal(provided, expected)) {
    return Response.json({ error: "Unauthorized" }, { status: 401 });
  }
  return null;
}

export function requireWrite(request: Request): Response | null {
  const expected = configured("BANKING_WRITE", "local-write");
  if (!expected) {
    return Response.json({ error: "Snapshot write key is not configured." }, { status: 503 });
  }
  const provided = request.headers.get("x-snapshot-write-token")?.trim() ?? "";
  if (!equal(provided, expected)) {
    return Response.json({ error: "Unauthorized" }, { status: 401 });
  }
  return null;
}
