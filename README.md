# BankingWidget

An iPhone home screen widget that displays banking details at a glance.

The containing app is **Banking**. It stores the snapshot URL and read API key in Keychain, caches the latest snapshot in an App Group, and the WidgetKit extension shows medium and large layouts.

Banking polls the snapshot app in the background and when the app opens. The snapshot app reads the latest row from Postgres. The in-app Refresh button only fetches that snapshot. It does not trigger the Grok bot. The shortcut that already runs after the notification still asks the bot to write a newer snapshot, and Banking picks that snapshot up on the next fetch.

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

- `GET /api/snapshot` uses the read key in `x-banking-read-token`. The iPhone app uses this route for launch, Refresh, background app refresh, widget updates, and the Shortcuts fetch action.
- `POST /api/refresh` still uses the read key and can notify Financial Advisor. The iPhone app does not call it.
- `POST /api/snapshot` and `GET /api/refresh` use the write key in `x-snapshot-write-token`
- `x-cursor-app-token` is left for the Grok Build API key. The snapshot app does not check that header.
- `POST /api/refresh` records a refresh request. When `SNAPSHOT_REFRESH_WEBHOOK` is set, the app POSTs to that URL with `Authorization: Bearer` taken from `SNAPSHOT_REFRESH_WEBHOOK_KEY`.
- `GET /api/refresh` lets Financial Advisor see whether a refresh is pending

The home page does not show balances. Set `BANKING_READ` and `BANKING_WRITE` in the environment. Do not commit those values, the webhook URL, or the webhook key.

```bash
cd snapshot-app
npm install
env -u DATABASE_URL BANKING_READ=local-read BANKING_WRITE=local-write npm run dev
```
