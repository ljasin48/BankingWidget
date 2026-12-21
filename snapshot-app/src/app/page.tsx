export default function HomePage() {
  return (
    <main style={{ maxWidth: 640, margin: "0 auto", padding: "64px 24px" }}>
      <p style={{ color: "#9bb09b", letterSpacing: "0.08em", fontSize: 13 }}>BANKING SNAPSHOT</p>
      <h1 style={{ fontSize: 40, lineHeight: 1.1, margin: "12px 0 16px" }}>
        Balances stay off this page.
      </h1>
      <p style={{ color: "#c5d2c5", lineHeight: 1.6 }}>
        Financial Advisor writes one snapshot here. The iPhone Banking app reads it with a
        separate key. This page does not show checking, savings, Platinum, brokerage,
        retirement, credit cards, loans, or transactions.
      </p>
      <ul style={{ color: "#c5d2c5", lineHeight: 1.8, paddingLeft: 20 }}>
        <li>
          <code>GET /api/snapshot</code> for the phone
        </li>
        <li>
          <code>POST /api/snapshot</code> for Financial Advisor
        </li>
        <li>
          <code>POST /api/refresh</code> when the phone asks for a newer snapshot
        </li>
      </ul>
    </main>
  );
}
