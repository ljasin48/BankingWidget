import Foundation
import WidgetKit

enum SnapshotCache {
    static let appGroupID = "group.com.loganjasin.RobinhoodBanking"
    static let storageKey = "banking.snapshot.cache"
    static let valuesHiddenKey = "banking.values.hidden"
    static let refreshingStartedKey = "banking.refreshing.startedAt"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    static func load() -> CachedBankingState {
        guard let data = defaults.data(forKey: storageKey) else {
            return .empty
        }
        do {
            return try decoder.decode(CachedBankingState.self, from: data)
        } catch {
            return .empty
        }
    }

    static func save(_ state: CachedBankingState, reloadWidgets: Bool = true) {
        do {
            let data = try encoder.encode(state)
            defaults.set(data, forKey: storageKey)
        } catch {
            defaults.removeObject(forKey: storageKey)
        }
        if reloadWidgets {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    static var valuesHidden: Bool {
        defaults.bool(forKey: valuesHiddenKey)
    }

    static func setValuesHidden(_ hidden: Bool) {
        defaults.set(hidden, forKey: valuesHiddenKey)
    }

    static func toggleValuesHidden() {
        setValuesHidden(!valuesHidden)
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

    static func seedSampleIfNeeded() {
        var state = load()
        guard state.displaySnapshot == nil else { return }
        let sample = SampleSnapshot.make()
        state.snapshot = sample
        state.lastGoodSnapshot = sample
        state.usingSampleData = true
        save(state)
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

        switch state.previewState {
        case .updated: return .updated
        case .stale: return .stale
        case .error: return .error
        case .offline: return .offline
        case .missingSource: return .missingSource
        case .automatic:
            break
        }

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
        case .stale:
            if state.previewState == .stale {
                return SampleSnapshot.make(stale: true)
            }
            return state.displaySnapshot
        case .error:
            if state.previewState == .error {
                return SampleSnapshot.make(missingPlatinum: true)
            }
            return state.lastGoodSnapshot ?? state.displaySnapshot
        case .offline:
            return state.lastGoodSnapshot ?? state.displaySnapshot ?? SampleSnapshot.make()
        case .missingSource:
            if state.previewState == .missingSource {
                return SampleSnapshot.make(missingPlatinum: true)
            }
            return state.displaySnapshot
        default:
            return state.displaySnapshot
        }
    }
}
