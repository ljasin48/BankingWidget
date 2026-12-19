# BankingWidget

An iPhone home screen widget that displays banking details at a glance.

The containing app is **Banking**. It stores the snapshot URL and read API key in Keychain, caches the latest snapshot in an App Group, and the WidgetKit extension shows medium and large layouts.

## Open

Open `RobinhoodBanking.xcodeproj` in Xcode. Add the medium or large Banking widget from the Home Screen.

## First build

This version can run on sample snapshot data. Do not commit real API keys, account numbers, routing numbers, or full card numbers.

## Snapshot app

`snapshot-app` stores the latest banking snapshot for the iPhone app.

- `GET /api/snapshot` uses the read key in `x-cursor-app-token`
- `POST /api/snapshot` uses the write key in `x-snapshot-write-token`
- `POST /api/refresh` records a phone refresh request
- `GET /api/refresh` lets Financial Advisor see whether a refresh is pending

The home page does not show balances. Set `SNAPSHOT_READ_KEY` and `SNAPSHOT_WRITE_KEY` in the environment. Do not commit those values.

```bash
cd snapshot-app
npm install
env -u DATABASE_URL SNAPSHOT_READ_KEY=local-read SNAPSHOT_WRITE_KEY=local-write npm run dev
```
