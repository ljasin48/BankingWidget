import assert from "node:assert/strict";
import test from "node:test";
import { mergeSnapshot, parseSnapshotWrite } from "../src/lib/snapshot.ts";

const banking = {
  updatedAt: "2026-12-21T12:00:00Z",
  checking: { balance: 10, sourceStatus: "ok" },
  savings: { balance: 20, sourceStatus: "ok" },
  platinum: { balance: 3, availableCredit: 7, sourceStatus: "ok" },
  transactions: [
    {
      id: "txn-1",
      date: "2026-12-19",
      merchant: "Sample Market",
      amount: -4.5,
      account: "checking",
      pending: false,
    },
  ],
  status: "ok",
};

test("live write parses retirement and creditCards and defaults cadence to live", () => {
  const write = parseSnapshotWrite({
    ...banking,
    brokerage: {
      stonks: { balance: 11, sourceStatus: "ok", source: "connector" },
      grokBot: { balance: 12, sourceStatus: "ok", source: "connector" },
      fidelityHsa: { balance: 13, sourceStatus: "ok", source: "connector" },
    },
    retirement: {
      amazon401k: { balance: 100, sourceStatus: "ok", source: "plaid" },
      rothIra: { balance: 200, sourceStatus: "ok", source: "connector" },
      traditionalIra: { balance: 300, sourceStatus: "ok", source: "connector" },
    },
    creditCards: {
      lowesSynchrony: {
        balance: 40,
        creditLimit: 500,
        availableCredit: 460,
        statementBalance: 35,
        nextDueDate: "2027-01-10",
        sourceStatus: "ok",
        source: "browser",
      },
      capitalOneQuicksilver: {
        balance: 50,
        nextDueDate: "2027-01-12",
        sourceStatus: "ok",
        source: "plaid",
      },
    },
  });
  assert.equal(write.provided.banking, true);
  assert.equal(write.snapshot.retirement?.cadence, "live");
  assert.equal(write.snapshot.creditCards?.cadence, "live");
  assert.equal((write.snapshot.retirement?.amazon401k as { balance: number }).balance, 100);
  assert.equal((write.snapshot.creditCards?.lowesSynchrony as { creditLimit: number }).creditLimit, 500);
});

test("live write that omits loans preserves existing loans on merge", () => {
  const existing = parseSnapshotWrite({
    ...banking,
    loans: {
      cadence: "monthly",
      updatedAt: "2026-12-01T12:00:00Z",
      dollarBankMortgage: {
        balance: 1000,
        interestRate: 0.05,
        monthlyPayment: 10,
        nextDueDate: "2027-01-01",
        escrowBalance: 200,
        maturityDate: "2050-01-01",
        sourceStatus: "ok",
        source: "browser",
      },
      chaletLoan: { balance: 500, monthlyPayment: 25, sourceStatus: "ok", source: "manual" },
    },
  }).snapshot;

  const live = parseSnapshotWrite({
    ...banking,
    updatedAt: "2026-12-21T15:00:00Z",
    brokerage: { stonks: { balance: 99, sourceStatus: "ok" } },
  });
  const merged = mergeSnapshot(existing, live);
  assert.equal(merged.updatedAt, "2026-12-21T15:00:00Z");
  assert.equal((merged.brokerage?.stonks as { balance: number }).balance, 99);
  assert.equal(merged.loans?.cadence, "monthly");
  assert.equal((merged.loans?.dollarBankMortgage as { balance: number }).balance, 1000);
  assert.equal(merged.loans?.updatedAt, "2026-12-01T12:00:00Z");
});

test("monthly loans-only write preserves banking and live optional sections", () => {
  const existing = parseSnapshotWrite({
    ...banking,
    brokerage: { stonks: { balance: 11, sourceStatus: "ok" } },
    retirement: { amazon401k: { balance: 100, sourceStatus: "ok", source: "plaid" } },
    creditCards: { capitalOneSavor: { balance: 22, sourceStatus: "ok", source: "plaid" } },
  }).snapshot;

  const monthly = parseSnapshotWrite({
    loans: {
      cadence: "monthly",
      updatedAt: "2026-12-21T16:00:00Z",
      nbtSolarLoan: {
        balance: 333,
        interestRate: 0.04,
        monthlyPayment: 40,
        nextDueDate: "2027-01-15",
        sourceStatus: "ok",
        source: "plaid",
      },
      allyModelYLease: {
        balance: 444,
        remainingPayments: 18,
        monthlyPayment: 500,
        nextDueDate: "2027-01-20",
        sourceStatus: "ok",
        source: "browser",
      },
    },
  });
  assert.equal(monthly.provided.banking, false);
  assert.equal(monthly.provided.loans, true);
  const merged = mergeSnapshot(existing, monthly);
  assert.equal((merged.checking as { balance: number }).balance, 10);
  assert.equal((merged.brokerage?.stonks as { balance: number }).balance, 11);
  assert.equal((merged.retirement?.amazon401k as { balance: number }).balance, 100);
  assert.equal((merged.creditCards?.capitalOneSavor as { balance: number }).balance, 22);
  assert.equal((merged.loans?.nbtSolarLoan as { balance: number }).balance, 333);
  assert.equal(merged.loans?.updatedAt, "2026-12-21T16:00:00Z");
  assert.equal(merged.updatedAt, existing.updatedAt);
});

test("loans section requires monthly cadence and updatedAt", () => {
  assert.throws(
    () =>
      parseSnapshotWrite({
        ...banking,
        loans: { cadence: "live", updatedAt: "2026-12-01T12:00:00Z" },
      }),
    /loans\.cadence must be "monthly"/,
  );
  assert.throws(
    () =>
      parseSnapshotWrite({
        ...banking,
        loans: { cadence: "monthly", dollarBankMortgage: { balance: 1 } },
      }),
    /loans\.updatedAt/,
  );
});

test("rejects forbidden account numbers and non-numeric balances", () => {
  assert.throws(() => parseSnapshotWrite({ ...banking, accountNumber: "123" }), /account numbers/);
  assert.throws(
    () =>
      parseSnapshotWrite({
        ...banking,
        retirement: { amazon401k: { balance: "100" } },
      }),
    /numeric/,
  );
});

test("live balances accept changeAmount, changePercent, and changeBasis", () => {
  const write = parseSnapshotWrite({
    ...banking,
    checking: {
      balance: 10,
      changeAmount: 1.25,
      changePercent: 14.28,
      changeBasis: "snapshot",
      sourceStatus: "ok",
    },
    brokerage: {
      stonks: {
        balance: 100,
        changeAmount: -2.5,
        changePercent: -2.44,
        changeBasis: "day",
        sourceStatus: "ok",
        source: "connector",
      },
    },
    retirement: {
      rothIra: {
        balance: 200,
        changeAmount: 3,
        changePercent: 1.5,
        changeBasis: "day",
        sourceStatus: "ok",
        source: "connector",
      },
    },
    creditCards: {
      capitalOneSavor: {
        balance: 50,
        changeAmount: 5,
        changePercent: 11.11,
        changeBasis: "snapshot",
        sourceStatus: "ok",
        source: "plaid",
      },
    },
  });
  assert.equal((write.snapshot.checking as { changeAmount: number }).changeAmount, 1.25);
  assert.equal((write.snapshot.checking as { changePercent: number }).changePercent, 14.28);
  assert.equal((write.snapshot.checking as { changeBasis: string }).changeBasis, "snapshot");
  assert.equal((write.snapshot.brokerage?.stonks as { changeBasis: string }).changeBasis, "day");
  assert.equal((write.snapshot.retirement?.rothIra as { changePercent: number }).changePercent, 1.5);
  assert.equal((write.snapshot.creditCards?.capitalOneSavor as { changeAmount: number }).changeAmount, 5);
});

test("rejects invalid changeBasis and non-numeric change fields", () => {
  assert.throws(
    () =>
      parseSnapshotWrite({
        ...banking,
        checking: { balance: 10, changeBasis: "week", sourceStatus: "ok" },
      }),
    /balance object/,
  );
  assert.throws(
    () =>
      parseSnapshotWrite({
        ...banking,
        savings: { balance: 20, changePercent: "1.5", sourceStatus: "ok" },
      }),
    /balance object/,
  );
});
