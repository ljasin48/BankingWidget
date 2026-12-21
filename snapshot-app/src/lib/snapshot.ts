import { sql } from "./db";

const accounts = new Set(["checking", "savings", "platinum"]);
const brokerageAccounts = ["stonks", "grokBot", "fidelityHsa"] as const;
const retirementAccounts = ["amazon401k", "rothIra", "traditionalIra"] as const;
const creditCardAccounts = [
  "lowesSynchrony",
  "capitalOneQuicksilver",
  "capitalOneSavor",
  "capitalOneVentureX",
] as const;
const loanAccounts = [
  "dollarBankMortgage",
  "nbtSolarLoan",
  "allyModelYLease",
  "chaletLoan",
] as const;
const sources = new Set(["connector", "plaid", "browser", "manual"]);
const cadences = new Set(["live", "monthly"]);
const changeBases = new Set(["day", "snapshot"]);
const optionalSections = ["brokerage", "retirement", "creditCards", "loans"] as const;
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
  brokerage?: Record<string, unknown>;
  retirement?: Record<string, unknown>;
  creditCards?: Record<string, unknown>;
  loans?: Record<string, unknown>;
  status?: string;
  error?: string | null;
};

export type ParsedSnapshotWrite = {
  snapshot: BankingSnapshot;
  provided: {
    banking: boolean;
    brokerage: boolean;
    retirement: boolean;
    creditCards: boolean;
    loans: boolean;
  };
};

function hasForbiddenKey(value: unknown): boolean {
  if (Array.isArray(value)) return value.some(hasForbiddenKey);
  if (!value || typeof value !== "object") return false;
  return Object.entries(value as Record<string, unknown>).some(([key, nested]) => {
    const normalized = key.toLowerCase().replace(/[^a-z0-9]/g, "");
    return forbidden.includes(normalized) || hasForbiddenKey(nested);
  });
}

function isIsoTimestamp(value: unknown): value is string {
  return typeof value === "string" && !Number.isNaN(Date.parse(value));
}

function isDateOnly(value: unknown): value is string {
  return typeof value === "string" && /^\d{4}-\d{2}-\d{2}$/.test(value) && !Number.isNaN(Date.parse(value));
}

function isOptionalNumber(value: unknown): boolean {
  return value === undefined || value === null || typeof value === "number";
}

function isOptionalString(value: unknown): boolean {
  return value === undefined || value === null || typeof value === "string";
}

function isBalance(value: unknown): value is Record<string, unknown> {
  if (!value || typeof value !== "object" || Array.isArray(value)) return false;
  const balance = value as Record<string, unknown>;
  if (!isOptionalNumber(balance.balance)) return false;
  if (!isOptionalNumber(balance.availableCredit)) return false;
  if (!isOptionalNumber(balance.creditLimit)) return false;
  if (!isOptionalNumber(balance.statementBalance)) return false;
  if (!isOptionalNumber(balance.interestRate)) return false;
  if (!isOptionalNumber(balance.monthlyPayment)) return false;
  if (!isOptionalNumber(balance.remainingPayments)) return false;
  if (!isOptionalNumber(balance.escrowBalance)) return false;
  // changeAmount is dollars. changePercent is percentage points (1.25 means +1.25%), not a decimal fraction.
  if (!isOptionalNumber(balance.changeAmount)) return false;
  if (!isOptionalNumber(balance.changePercent)) return false;
  if (!isOptionalString(balance.sourceStatus)) return false;
  if ("source" in balance && balance.source !== null && balance.source !== undefined) {
    if (typeof balance.source !== "string" || !sources.has(balance.source)) return false;
  }
  if ("cadence" in balance && balance.cadence !== null && balance.cadence !== undefined) {
    if (typeof balance.cadence !== "string" || !cadences.has(balance.cadence)) return false;
  }
  if ("changeBasis" in balance && balance.changeBasis !== null && balance.changeBasis !== undefined) {
    if (typeof balance.changeBasis !== "string" || !changeBases.has(balance.changeBasis)) return false;
  }
  if ("asOf" in balance && balance.asOf !== null && balance.asOf !== undefined && !isIsoTimestamp(balance.asOf)) {
    return false;
  }
  if (
    "nextDueDate" in balance &&
    balance.nextDueDate !== null &&
    balance.nextDueDate !== undefined &&
    !isDateOnly(balance.nextDueDate)
  ) {
    return false;
  }
  if (
    "maturityDate" in balance &&
    balance.maturityDate !== null &&
    balance.maturityDate !== undefined &&
    !isDateOnly(balance.maturityDate)
  ) {
    return false;
  }
  return true;
}

function parseAccountMap(
  value: unknown,
  keys: readonly string[],
  label: string,
): Record<string, unknown> | undefined {
  if (value === undefined || value === null) return undefined;
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    throw new Error(`${label} must be an object when present.`);
  }
  const raw = value as Record<string, unknown>;
  const out: Record<string, unknown> = {};
  for (const key of keys) {
    if (!(key in raw) || raw[key] === undefined || raw[key] === null) continue;
    if (!isBalance(raw[key])) {
      throw new Error(`${label}.${key} must be a balance object with numeric amounts.`);
    }
    out[key] = raw[key];
  }
  return out;
}

function parseSection(
  value: unknown,
  keys: readonly string[],
  label: string,
  defaultCadence: "live" | "monthly",
  requireUpdatedAt: boolean,
): Record<string, unknown> | undefined {
  if (value === undefined || value === null) return undefined;
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    throw new Error(`${label} must be an object when present.`);
  }
  const raw = value as Record<string, unknown>;
  const accountsMap = parseAccountMap(raw, keys, label) ?? {};
  const section: Record<string, unknown> = { ...accountsMap };

  if ("cadence" in raw && raw.cadence !== undefined && raw.cadence !== null) {
    if (typeof raw.cadence !== "string" || !cadences.has(raw.cadence)) {
      throw new Error(`${label}.cadence must be "live" or "monthly".`);
    }
    section.cadence = raw.cadence;
  } else {
    section.cadence = defaultCadence;
  }

  if ("updatedAt" in raw && raw.updatedAt !== undefined && raw.updatedAt !== null) {
    if (!isIsoTimestamp(raw.updatedAt)) {
      throw new Error(`${label}.updatedAt must be an ISO-8601 timestamp.`);
    }
    section.updatedAt = raw.updatedAt;
  } else if ("asOf" in raw && raw.asOf !== undefined && raw.asOf !== null) {
    if (!isIsoTimestamp(raw.asOf)) {
      throw new Error(`${label}.asOf must be an ISO-8601 timestamp.`);
    }
    section.updatedAt = raw.asOf;
  } else if (requireUpdatedAt) {
    throw new Error(`${label}.updatedAt (or asOf) is required.`);
  }

  if ("source" in raw && raw.source !== undefined && raw.source !== null) {
    if (typeof raw.source !== "string" || !sources.has(raw.source)) {
      throw new Error(`${label}.source must be connector, plaid, browser, or manual.`);
    }
    section.source = raw.source;
  }

  return section;
}

/**
 * Parses a POST body into a snapshot fragment.
 * Live writes must include banking fields. Monthly-only writes may send only `loans`
 * (plus optional top-level updatedAt) when an existing snapshot can supply banking.
 */
export function parseSnapshotWrite(body: unknown): ParsedSnapshotWrite {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    throw new Error("Snapshot body must be a JSON object.");
  }
  if (hasForbiddenKey(body)) {
    throw new Error("Snapshot must not include account numbers, routing numbers, or full card numbers.");
  }
  const raw = body as Record<string, unknown>;
  const provided = {
    banking: "checking" in raw || "savings" in raw || "platinum" in raw || "transactions" in raw,
    brokerage: "brokerage" in raw,
    retirement: "retirement" in raw,
    creditCards: "creditCards" in raw,
    loans: "loans" in raw,
  };

  if (!provided.banking && !provided.loans) {
    throw new Error("POST must include banking fields or a loans section.");
  }

  let checking = raw.checking;
  let savings = raw.savings;
  let platinum = raw.platinum;
  let transactions = raw.transactions;
  let updatedAt = raw.updatedAt;

  if (provided.banking) {
    if (!isBalance(checking) || !isBalance(savings) || !isBalance(platinum)) {
      throw new Error("checking, savings, and platinum must be balance objects.");
    }
    if (!Array.isArray(transactions) || transactions.length > 40) {
      throw new Error("transactions must be an array of at most 40 items.");
    }
    for (const item of transactions) {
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
    if (!isIsoTimestamp(updatedAt)) {
      throw new Error("updatedAt must be an ISO-8601 timestamp.");
    }
  } else {
    // Monthly-only write: banking comes from the stored snapshot during merge.
    checking = { balance: null, sourceStatus: "missing" };
    savings = { balance: null, sourceStatus: "missing" };
    platinum = { balance: null, sourceStatus: "missing" };
    transactions = [];
    if (updatedAt !== undefined && updatedAt !== null && !isIsoTimestamp(updatedAt)) {
      throw new Error("updatedAt must be an ISO-8601 timestamp.");
    }
    updatedAt = isIsoTimestamp(updatedAt) ? updatedAt : new Date(0).toISOString();
  }

  const snapshot: BankingSnapshot = {
    updatedAt: updatedAt as string,
    checking: checking as Record<string, unknown>,
    savings: savings as Record<string, unknown>,
    platinum: platinum as Record<string, unknown>,
    transactions: transactions as unknown[],
    status: typeof raw.status === "string" ? raw.status : "ok",
    error: typeof raw.error === "string" ? raw.error : null,
  };

  if (provided.brokerage) {
    const brokerage = parseAccountMap(raw.brokerage, brokerageAccounts, "brokerage");
    if (brokerage) snapshot.brokerage = brokerage;
  }
  if (provided.retirement) {
    const retirement = parseSection(raw.retirement, retirementAccounts, "retirement", "live", false);
    if (retirement) snapshot.retirement = retirement;
  }
  if (provided.creditCards) {
    const creditCards = parseSection(raw.creditCards, creditCardAccounts, "creditCards", "live", false);
    if (creditCards) snapshot.creditCards = creditCards;
  }
  if (provided.loans) {
    const loans = parseSection(raw.loans, loanAccounts, "loans", "monthly", true);
    if (loans) {
      if (loans.cadence !== "monthly") {
        throw new Error('loans.cadence must be "monthly".');
      }
      snapshot.loans = loans;
    }
  }

  return { snapshot, provided };
}

/** @deprecated Prefer parseSnapshotWrite + mergeSnapshot for POST. */
export function parseSnapshot(body: unknown): BankingSnapshot {
  const { snapshot, provided } = parseSnapshotWrite(body);
  if (!provided.banking) {
    throw new Error("checking, savings, platinum, and transactions are required.");
  }
  return snapshot;
}

/**
 * Merge an incoming write onto the stored snapshot.
 * - Live writes replace banking and any live optional sections they include.
 * - Omitted optional sections keep their previously stored values.
 * - Monthly-only writes replace `loans` and keep all live fields.
 */
export function mergeSnapshot(
  existing: BankingSnapshot | null,
  write: ParsedSnapshotWrite,
): BankingSnapshot {
  const { snapshot: incoming, provided } = write;

  if (!provided.banking) {
    if (!existing) {
      throw new Error("A loans-only write requires an existing banking snapshot.");
    }
    const merged: BankingSnapshot = {
      ...existing,
      loans: provided.loans ? incoming.loans : existing.loans,
      status: typeof incoming.status === "string" ? incoming.status : existing.status,
      error: incoming.error !== undefined ? incoming.error : existing.error,
    };
    return merged;
  }

  const merged: BankingSnapshot = {
    updatedAt: incoming.updatedAt,
    checking: incoming.checking,
    savings: incoming.savings,
    platinum: incoming.platinum,
    transactions: incoming.transactions,
    status: incoming.status,
    error: incoming.error,
  };

  for (const key of optionalSections) {
    if (provided[key]) {
      const value = incoming[key];
      if (value !== undefined) {
        merged[key] = value;
      }
    } else if (existing?.[key] !== undefined) {
      merged[key] = existing[key];
    }
  }

  return merged;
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
