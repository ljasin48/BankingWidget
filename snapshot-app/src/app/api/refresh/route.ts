import { requireRead, requireWrite } from "@/lib/auth";
import { refreshState, requestRefresh } from "@/lib/snapshot";

export const dynamic = "force-dynamic";

export async function GET(request: Request) {
  const denied = requireWrite(request);
  if (denied) return denied;
  return Response.json(await refreshState());
}

export async function POST(request: Request) {
  const denied = requireRead(request);
  if (denied) return denied;
  const requestedAt = await requestRefresh();
  const webhook = process.env.SNAPSHOT_REFRESH_WEBHOOK?.trim() ?? "";
  if (webhook) {
    const webhookKey = process.env.SNAPSHOT_REFRESH_WEBHOOK_KEY?.trim() ?? "";
    if (!webhookKey) {
      return Response.json(
        {
          ok: false,
          requestedAt,
          error: "Refresh was recorded, but the refresh webhook key is not configured.",
        },
        { status: 502 },
      );
    }
    try {
      await fetch(webhook, {
        method: "POST",
        headers: { Authorization: `Bearer ${webhookKey}` },
      });
    } catch {
      return Response.json(
        { ok: false, requestedAt, error: "Refresh was recorded, but Financial Advisor could not be reached." },
        { status: 502 },
      );
    }
  }
  return Response.json({ ok: true, requestedAt }, { status: 202 });
}
