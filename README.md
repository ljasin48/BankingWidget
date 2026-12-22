# BankingWidget

An iPhone home screen widget that displays banking details at a glance.

The containing app is **Banking**. It stores the snapshot URL, Grok Build API key, and BANKING_READ in Keychain, caches the latest snapshot in an App Group, and the WidgetKit extension shows the medium and large Banking widgets plus large Investments, Retirement, and Loans widgets. Each widget keeps its own eye-toggle hide state. The app home shows the same account balances under **Assets** (bank accounts, investments, retirement) and **Liabilities** (loans, credit cards). It does not list recent transactions. Snapshot requests send the Grok Build API key in `x-cursor-app-token` and BANKING_READ in `x-banking-read-token`.

Banking polls the snapshot app in the background and when the app opens. The snapshot app reads the latest row from Postgres. Pull to refresh, and the widget refresh button, only fetch that snapshot. They do not trigger the Grok bot. The shortcut that already runs after the notification still asks the bot to write a newer snapshot, and Banking picks that snapshot up on the next fetch.

A shortcut can also ask Banking to fetch immediately, after the bot has written:

- Shortcuts action: **Fetch Banking Snapshot**
- URL: `robinhoodbanking://fetch`

Both only read the snapshot. They do not trigger the Grok bot.

### Open apps from widget rows

Tapping a balance row on the Banking, Investments, Retirement, or Loans widget opens Banking with `robinhoodbanking://open?app=<id>`, then Banking forwards to the matching app (or an HTTPS page if the app is not installed / has no known scheme). WidgetKit always activates Banking first, so there is a brief hop.

| `app` id | Used by | Preferred | Fallback |
| --- | --- | --- | --- |
| `robinhoodBanking` | Checking, Savings | Robinhood Banking app via universal link https://robinhood.com/banking/app | same URL in Safari |
| `robinhoodCreditCard` | Platinum Card | Robinhood Banking app via universal link https://robinhood.com/creditcard/app | same URL in Safari |
| `robinhood` | Stonks, Grok Bot, Roth IRA, Traditional IRA | `robinhood://` | https://robinhood.com/ |
| `fidelity` | HSA | `fidelity://home` | https://www.fidelity.com/ |
| `fidelityNetBenefits` | Amazon 401k | `fidelity://home` | https://nb.fidelity.com/ |
| `dollarBank` | Mortgage | `dollarbankmobile://` | https://www.dollarbank.com/ |
| `ally` | Ally Auto | `ally://` | https://www.ally.com/auto/ |
| `nbt` | Solar Loan | `com.nbtbank.ACIMobile://` | https://www.nbt.bank/ |
| `venmo` | Chalet Loan | `venmo://` | https://venmo.com/ |
| `synchronyLowes` | MyLowe's Card | `mysynchrony://` (MySynchrony) | https://www.synchrony.com/partner/lowes |

Banking tries the preferred URL first and opens the fallback only if iOS reports the open failed. It does not gate on `canOpenURL`, which is deprecated in iOS 27.

Eye toggle and refresh stay as App Intents and do not open other apps.

## Open

Open `RobinhoodBanking.xcodeproj` in Xcode. Add the medium or large Banking widget, or the large Investments, Retirement, or Loans widget, from the Home Screen. The Loans widget shows monthly loan balances plus live MyLowe's Card (`creditCards.lowesSynchrony`).

### Snapshot JSON contract

Required live banking fields on a live write:

- `updatedAt` ISO-8601 UTC
- `checking`, `savings`, `platinum` balance objects
- `transactions` array (max 40)

Optional live sections (omit to preserve the previously stored section):

- `brokerage`: `stonks`, `grokBot`, `fidelityHsa`
- `retirement` with `cadence: "live"`: `amazon401k`, `rothIra`, `traditionalIra`
- `creditCards` with `cadence: "live"`: `lowesSynchrony`, `capitalOneQuicksilver`, `capitalOneSavor`, `capitalOneVentureX`

Optional monthly section (omit on live writes to preserve prior loans):

- `loans` with required `cadence: "monthly"` and `updatedAt` (or `asOf`): `dollarBankMortgage`, `nbtSolarLoan`, `allyModelYLease`, `chaletLoan`

Balance objects use numeric amounts. Optional fields include `sourceStatus`, `source` (`connector` | `plaid` | `browser` | `manual`), `availableCredit`, `creditLimit`, `statementBalance`, `interestRate`, `monthlyPayment`, `remainingPayments`, `escrowBalance`, `nextDueDate` (`YYYY-MM-DD`), `maturityDate` (`YYYY-MM-DD`), per-account `asOf`, and live change fields `changeAmount` (dollars), `changePercent` (percentage points: `1.25` means +1.25%, not `0.0125`), and `changeBasis` (`day` | `snapshot`). No account, routing, or full card numbers.

`POST /api/snapshot` merges by section. A live write replaces banking and any live sections it includes, and keeps omitted `loans`. A loans-only monthly write replaces `loans` and keeps banking plus live optional sections. The hosted snapshot app must be republished before merge and the new fields are live.

## First build

The app needs a snapshot URL, Grok Build API key, and BANKING_READ before it can load balances. Do not commit real API keys, account numbers, routing numbers, or full card numbers.

## Snapshot app

`snapshot-app` stores the latest banking snapshot for the iPhone app.

- `GET /api/snapshot` uses the read key in `x-banking-read-token`. The iPhone app also sends the Grok Build API key in `x-cursor-app-token` so the request can pass the private-app gate. The iPhone app uses this route for launch, pull to refresh, the widget refresh button, background app refresh, widget updates, and the Shortcuts fetch action.
- `POST /api/refresh` still uses the read key and can notify Financial Advisor. The iPhone app does not call it.
- `POST /api/snapshot` and `GET /api/refresh` use the write key in `x-snapshot-write-token`
- The snapshot app checks `BANKING_READ` on `x-banking-read-token`. It does not check `x-cursor-app-token`.
- `POST /api/refresh` records a refresh request. When `SNAPSHOT_REFRESH_WEBHOOK` is set, the app POSTs to that URL with `Authorization: Bearer` taken from `SNAPSHOT_REFRESH_WEBHOOK_KEY`.
- `GET /api/refresh` lets Financial Advisor see whether a refresh is pending

The home page does not show balances. Set `BANKING_READ` and `BANKING_WRITE` in the environment. Do not commit those values, the webhook URL, or the webhook key.

```bash
cd snapshot-app
npm install
env -u DATABASE_URL BANKING_READ=local-read BANKING_WRITE=local-write npm run dev
```
