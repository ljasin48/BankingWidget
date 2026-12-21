import assert from "node:assert/strict";
import test from "node:test";

const base = process.env.SNAPSHOT_TEST_URL ?? "http://127.0.0.1:43123";
const readKey = process.env.BANKING_READ ?? "local-read";
const writeKey = process.env.BANKING_WRITE ?? "local-write";

const sample = {
  updatedAt: "2026-12-19T12:00:00Z",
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

test("home page does not include balances", async () => {
  const response = await fetch(base);
  const html = await response.text();
  assert.equal(response.status, 200);
  assert.match(html, /Balances stay off this page/);
  assert.doesNotMatch(html, /checking\.balance|Sample Market|2418/);
});

test("snapshot routes reject a missing key", async () => {
  const response = await fetch(`${base}/api/snapshot`);
  assert.equal(response.status, 401);
});

test("write key cannot read the snapshot", async () => {
  const response = await fetch(`${base}/api/snapshot`, {
    headers: { "x-banking-read-token": writeKey },
  });
  assert.equal(response.status, 401);
});

test("Grok Build gate header is not the snapshot read key", async () => {
  const response = await fetch(`${base}/api/snapshot`, {
    headers: { "x-cursor-app-token": readKey },
  });
  assert.equal(response.status, 401);
});

test("banking-only write still stores checking, savings, and platinum", async () => {
  const written = await fetch(`${base}/api/snapshot`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "x-snapshot-write-token": writeKey,
    },
    body: JSON.stringify(sample),
  });
  assert.equal(written.status, 200);

  const read = await fetch(`${base}/api/snapshot`, {
    headers: { "x-banking-read-token": readKey },
  });
  assert.equal(read.status, 200);
  const body = await read.json();
  assert.equal(body.checking.balance, 10);
  assert.equal(body.savings.balance, 20);
  assert.equal(body.platinum.balance, 3);
  assert.equal(body.brokerage, undefined);
});

test("write then read brokerage balances", async () => {
  const payload = {
    ...sample,
    brokerage: {
      stonks: { balance: 11, sourceStatus: "ok" },
      grokBot: { balance: 12, sourceStatus: "ok" },
      fidelityHsa: { balance: 13, sourceStatus: "ok" },
    },
  };
  const written = await fetch(`${base}/api/snapshot`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "x-snapshot-write-token": writeKey,
    },
    body: JSON.stringify(payload),
  });
  assert.equal(written.status, 200);

  const read = await fetch(`${base}/api/snapshot`, {
    headers: { "x-banking-read-token": readKey },
  });
  assert.equal(read.status, 200);
  const body = await read.json();
  assert.equal(body.checking.balance, 10);
  assert.equal(body.brokerage.stonks.balance, 11);
  assert.equal(body.brokerage.grokBot.balance, 12);
  assert.equal(body.brokerage.fidelityHsa.balance, 13);
});

test("write rejects a non-numeric brokerage balance", async () => {
  const response = await fetch(`${base}/api/snapshot`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "x-snapshot-write-token": writeKey,
    },
    body: JSON.stringify({
      ...sample,
      brokerage: { stonks: { balance: "11" } },
    }),
  });
  assert.equal(response.status, 400);
});

test("write then read the snapshot", async () => {
  const written = await fetch(`${base}/api/snapshot`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "x-snapshot-write-token": writeKey,
    },
    body: JSON.stringify(sample),
  });
  assert.equal(written.status, 200);

  const read = await fetch(`${base}/api/snapshot`, {
    headers: { "x-banking-read-token": readKey },
  });
  assert.equal(read.status, 200);
  const body = await read.json();
  assert.equal(body.checking.balance, 10);
  assert.equal(body.transactions[0].merchant, "Sample Market");
});

test("write rejects account numbers", async () => {
  const response = await fetch(`${base}/api/snapshot`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "x-snapshot-write-token": writeKey,
    },
    body: JSON.stringify({ ...sample, accountNumber: "123" }),
  });
  assert.equal(response.status, 400);
});

test("refresh rejects the Grok Build gate header as a read key", async () => {
  const response = await fetch(`${base}/api/refresh`, {
    method: "POST",
    headers: { "x-cursor-app-token": readKey },
  });
  assert.equal(response.status, 401);
});

test("refresh records a request", async () => {
  const response = await fetch(`${base}/api/refresh`, {
    method: "POST",
    headers: { "x-banking-read-token": readKey },
  });
  assert.equal(response.status, 202);
  const state = await fetch(`${base}/api/refresh`, {
    headers: { "x-snapshot-write-token": writeKey },
  });
  assert.equal(state.status, 200);
  const body = await state.json();
  assert.equal(body.pending, true);
});
