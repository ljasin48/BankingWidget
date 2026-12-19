import { timingSafeEqual } from "node:crypto";

function equal(left: string, right: string): boolean {
  const a = Buffer.from(left);
  const b = Buffer.from(right);
  if (a.length !== b.length) return false;
  return timingSafeEqual(a, b);
}

function configured(name: "SNAPSHOT_READ_KEY" | "SNAPSHOT_WRITE_KEY"): string {
  return process.env[name]?.trim() ?? "";
}

export function requireRead(request: Request): Response | null {
  const expected = configured("SNAPSHOT_READ_KEY");
  if (!expected) {
    return Response.json({ error: "Snapshot read key is not configured." }, { status: 503 });
  }
  const provided = request.headers.get("x-cursor-app-token")?.trim() ?? "";
  if (!equal(provided, expected)) {
    return Response.json({ error: "Unauthorized" }, { status: 401 });
  }
  return null;
}

export function requireWrite(request: Request): Response | null {
  const expected = configured("SNAPSHOT_WRITE_KEY");
  if (!expected) {
    return Response.json({ error: "Snapshot write key is not configured." }, { status: 503 });
  }
  const provided = request.headers.get("x-snapshot-write-token")?.trim() ?? "";
  if (!equal(provided, expected)) {
    return Response.json({ error: "Unauthorized" }, { status: 401 });
  }
  return null;
}
