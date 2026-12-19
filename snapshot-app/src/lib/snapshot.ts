import { sql } from "./db";

const accounts = new Set(["checking", "savings", "platinum"]);
const forbidden = [
  "accountnumber",
  "account_number",
  "routingnumber",
  "routing_number",
  "cardnumber",
  "card_number",
  "fullcardnumber",
  "pan",
];

export type BankingSnapshot = {
  updatedAt: string;
  checking: Record<string, unknown>;
  savings: Record<string, unknown>;
  platinum: Record<string, unknown>;
  transactions: unknown[];
  status?: string;
  error?: string | null;
};

function hasForbiddenKey(value: unknown): boolean {
  if (Array.isArray(value)) return value.some(hasForbiddenKey);
  if (!value || typeof value !== "object") return false;
  return Object.entries(value as Record<string, unknown>).some(([key, nested]) => {
    const normalized = key.toLowerCase().replace(/[^a-z0-9]/g, "");
    return forbidden.includes(normalized) || hasForbiddenKey(nested);
  });
}

function isBalance(value: unknown): value is Record<string, unknown> {
  if (!value || typeof value !== "object" || Array.isArray(value)) return false;
  const balance = value as Record<string, unknown>;
  if ("balance" in balance && balance.balance !== null && typeof balance.balance !== "number") {
    return false;
  }
  if (
    "availableCredit" in balance &&
    balance.availableCredit !== null &&
    typeof balance.availableCredit !== "number"
  ) {
    return false;
  }
  if ("sourceStatus" in balance && balance.sourceStatus !== null && typeof balance.sourceStatus !== "string") {
    return false;
  }
  return true;
}

export function parseSnapshot(body: unknown): BankingSnapshot {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    throw new Error("Snapshot body must be a JSON object.");
  }
  if (hasForbiddenKey(body)) {
    throw new Error("Snapshot must not include account numbers, routing numbers, or full card numbers.");
  }
  const raw = body as Record<string, unknown>;
  if (typeof raw.updatedAt !== "string" || Number.isNaN(Date.parse(raw.updatedAt))) {
    throw new Error("updatedAt must be an ISO-8601 timestamp.");
  }
  if (!isBalance(raw.checking) || !isBalance(raw.savings) || !isBalance(raw.platinum)) {
    throw new Error("checking, savings, and platinum must be balance objects.");
  }
  if (!Array.isArray(raw.transactions) || raw.transactions.length > 40) {
    throw new Error("transactions must be an array of at most 40 items.");
  }
  for (const item of raw.transactions) {
    if (!item || typeof item !== "object" || Array.isArray(item)) {
      throw new Error("Each transaction must be an object.");
    }
    const txn = item as Record<string, unknown>;
    if (typeof txn.merchant !== "string" || typeof txn.amount !== "number") {
      throw new Error("Each transaction needs a merchant and amount.");
    }
    if (typeof txn.account !== "string" || !accounts.has(txn.account.toLowerCase())) {
      throw new Error("Each transaction account must be checking, savings, or platinum.");
    }
    if (typeof txn.date !== "string" || Number.isNaN(Date.parse(txn.date))) {
      throw new Error("Each transaction needs a date.");
    }
  }
  return {
    updatedAt: raw.updatedAt,
    checking: raw.checking,
    savings: raw.savings,
    platinum: raw.platinum,
    transactions: raw.transactions,
    status: typeof raw.status === "string" ? raw.status : "ok",
    error: typeof raw.error === "string" ? raw.error : null,
  };
}

export async function readSnapshot(): Promise<BankingSnapshot | null> {
  const rows = await sql<{ payload: BankingSnapshot }>(
    "select payload from banking_snapshot where id = 1",
  );
  return rows[0]?.payload ?? null;
}

export async function writeSnapshot(snapshot: BankingSnapshot): Promise<void> {
  await sql(
    `insert into banking_snapshot (id, payload, updated_at, stored_at)
     values (1, $1::jsonb, $2::timestamptz, now())
     on conflict (id) do update
       set payload = excluded.payload,
           updated_at = excluded.updated_at,
           stored_at = now()`,
    [JSON.stringify(snapshot), snapshot.updatedAt],
  );
  await sql(
    `insert into snapshot_refresh (id, completed_at)
     values (1, now())
     on conflict (id) do update set completed_at = now()`,
  );
}

export async function requestRefresh(): Promise<string> {
  const rows = await sql<{ requested_at: Date | string }>(
    `insert into snapshot_refresh (id, requested_at)
     values (1, now())
     on conflict (id) do update set requested_at = now()
     returning requested_at`,
  );
  const requested = rows[0]?.requested_at;
  return requested instanceof Date ? requested.toISOString() : String(requested);
}

export async function refreshState(): Promise<{
  requestedAt: string | null;
  completedAt: string | null;
  pending: boolean;
}> {
  const rows = await sql<{ requested_at: Date | string | null; completed_at: Date | string | null }>(
    "select requested_at, completed_at from snapshot_refresh where id = 1",
  );
  const row = rows[0];
  const requestedAt = row?.requested_at
    ? row.requested_at instanceof Date
      ? row.requested_at.toISOString()
      : String(row.requested_at)
    : null;
  const completedAt = row?.completed_at
    ? row.completed_at instanceof Date
      ? row.completed_at.toISOString()
      : String(row.completed_at)
    : null;
  const pending = Boolean(requestedAt && (!completedAt || requestedAt > completedAt));
  return { requestedAt, completedAt, pending };
}
