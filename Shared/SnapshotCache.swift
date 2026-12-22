import Foundation
import WidgetKit

enum SnapshotCache {
    static let appGroupID = "group.com.loganjasin.RobinhoodBanking"
    static let storageKey = "banking.snapshot.cache"
    static let valuesHiddenKeyPrefix = "banking.values.hidden."
    static let appValuesHiddenKey = "banking.values.hidden.app"
    static let refreshingStartedKey = "banking.refreshing.startedAt"

    /// Must match each `Widget` struct's `kind` string exactly.
    static let bankingWidgetKind = "BankingWidget"
    static let brokerageWidgetKind = "BrokerageWidget"
    static let retirementWidgetKind = "RetirementWidget"
    static let loansWidgetKind = "LoansWidget"

    static let widgetKinds = [
        bankingWidgetKind,
        brokerageWidgetKind,
        retirementWidgetKind,
        loansWidgetKind,
    ]

    /// App Group defaults only — never fall back to `.standard`.
    static var defaults: UserDefaults {
        guard let suite = UserDefaults(suiteName: appGroupID) else {
            preconditionFailure("App Group \(appGroupID) is unavailable; check entitlements.")
        }
        return suite
    }

    static func load() -> CachedBankingState {
        guard let data = defaults.data(forKey: storageKey) else {
            return .empty
        }
        if isLegacySampleCache(data) {
            defaults.removeObject(forKey: storageKey)
            return .empty
        }
        do {
            return try decoder.decode(CachedBankingState.self, from: data)
        } catch {
            return .empty
        }
    }

    /// Drop caches written by the old sample-snapshot path so fake balances cannot linger.
    private static func isLegacySampleCache(_ data: Data) -> Bool {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return false
        }
        return object["usingSampleData"] as? Bool == true
    }

    static func save(_ state: CachedBankingState, reloadWidgets: Bool = true) {
        do {
            let data = try encoder.encode(state)
            defaults.set(data, forKey: storageKey)
        } catch {
            defaults.removeObject(forKey: storageKey)
        }
        if reloadWidgets {
            reloadAllWidgetTimelines()
        }
    }

    private static func valuesHiddenKey(for kind: String) -> String {
        valuesHiddenKeyPrefix + kind
    }

    /// Per-widget hide state. Banking / Investments / Retirement / Loans are independent.
    static func valuesHidden(for kind: String) -> Bool {
        defaults.bool(forKey: valuesHiddenKey(for: kind))
    }

    static func setValuesHidden(_ hidden: Bool, for kind: String) {
        defaults.set(hidden, forKey: valuesHiddenKey(for: kind))
        defaults.synchronize()
    }

    static func toggleValuesHidden(for kind: String) {
        setValuesHidden(!valuesHidden(for: kind), for: kind)
    }

    /// In-app hide flag. Independent of each widget's eye toggle.
    static var appValuesHidden: Bool {
        defaults.bool(forKey: appValuesHiddenKey)
    }

    static func setAppValuesHidden(_ hidden: Bool) {
        defaults.set(hidden, forKey: appValuesHiddenKey)
        defaults.synchronize()
    }

    /// Reload only one widget kind (used by the per-widget eye toggle).
    static func reloadWidgetTimeline(ofKind kind: String) {
        WidgetCenter.shared.reloadTimelines(ofKind: kind)
    }

    /// Reload every Banking home-screen widget (snapshot data updates only).
    static func reloadAllWidgetTimelines() {
        let center = WidgetCenter.shared
        for kind in widgetKinds {
            center.reloadTimelines(ofKind: kind)
        }
        center.reloadAllTimelines()
    }

    static var isRefreshing: Bool {
        let started = defaults.double(forKey: refreshingStartedKey)
        guard started > 0 else { return false }
        return Date().timeIntervalSince1970 - started < 75
    }

    static func setRefreshing(_ refreshing: Bool) {
        if refreshing {
            defaults.set(Date().timeIntervalSince1970, forKey: refreshingStartedKey)
        } else {
            defaults.removeObject(forKey: refreshingStartedKey)
        }
    }

    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

enum SnapshotPresentationResolver {
    static let staleInterval: TimeInterval = 24 * 60 * 60

    static func presentation(
        for state: CachedBankingState,
        now: Date = Date(),
        isRefreshing: Bool = false
    ) -> SnapshotPresentation {
        if isRefreshing { return .refreshing }

        if state.lastFetchWasOffline {
            return .offline
        }
        if state.lastFetchError != nil {
            return .error
        }
        guard let snapshot = state.displaySnapshot else {
            return .setup
        }
        if snapshot.isPartial {
            return .missingSource
        }
        if now.timeIntervalSince(snapshot.updatedAt) > staleInterval {
            return .stale
        }
        return .updated
    }

    static func displaySnapshot(for state: CachedBankingState, presentation: SnapshotPresentation) -> BankingSnapshot? {
        switch presentation {
        case .error, .offline:
            return state.lastGoodSnapshot ?? state.displaySnapshot
        default:
            return state.displaySnapshot
        }
    }
}
