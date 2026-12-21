import { requireRead, requireWrite } from "@/lib/auth";
import { mergeSnapshot, parseSnapshotWrite, readSnapshot, writeSnapshot } from "@/lib/snapshot";

export const dynamic = "force-dynamic";

export async function GET(request: Request) {
  const denied = requireRead(request);
  if (denied) return denied;
  const snapshot = await readSnapshot();
  if (!snapshot) {
    return Response.json({ error: "No snapshot has been written yet." }, { status: 404 });
  }
  return Response.json(snapshot);
}

export async function POST(request: Request) {
  const denied = requireWrite(request);
  if (denied) return denied;
  const raw = await request.text();
  if (raw.length > 64_000) {
    return Response.json({ error: "Snapshot body is too large." }, { status: 413 });
  }
  let body: unknown;
  try {
    body = JSON.parse(raw);
  } catch {
    return Response.json({ error: "Snapshot body must be JSON." }, { status: 400 });
  }
  try {
    const write = parseSnapshotWrite(body);
    const existing = await readSnapshot();
    const snapshot = mergeSnapshot(existing, write);
    await writeSnapshot(snapshot);
    return Response.json({ ok: true, updatedAt: snapshot.updatedAt });
  } catch (error) {
    const message = error instanceof Error ? error.message : "Snapshot could not be saved.";
    return Response.json({ error: message }, { status: 400 });
  }
}
