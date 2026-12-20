# BankingWidget

An iPhone home screen widget that displays banking details at a glance.

The containing app is **Banking**. It stores the snapshot URL, Grok Build API key, and BANKING_READ in Keychain, caches the latest snapshot in an App Group, and the WidgetKit extension shows medium and large layouts. Snapshot requests send the Grok Build API key in `x-cursor-app-token` and BANKING_READ in `x-banking-read-token`.

Banking polls the snapshot app in the background and when the app opens. The snapshot app reads the latest row from Postgres. Pull to refresh, and the widget refresh button, only fetch that snapshot. They do not trigger the Grok bot. The shortcut that already runs after the notification still asks the bot to write a newer snapshot, and Banking picks that snapshot up on the next fetch.

A shortcut can also ask Banking to fetch immediately, after the bot has written:

- Shortcuts action: **Fetch Banking Snapshot**
- URL: `robinhoodbanking://fetch`

Both only read the snapshot. They do not trigger the Grok bot.

## Open

Open `RobinhoodBanking.xcodeproj` in Xcode. Add the medium or large Banking widget from the Home Screen.

## First build

This version can run on sample snapshot data. Do not commit real API keys, account numbers, routing numbers, or full card numbers.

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
