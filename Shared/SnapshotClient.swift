import Foundation
import Network

enum SnapshotClientError: LocalizedError {
    case notConfigured
    case invalidURL
    case unauthorized
    case http(Int)
    case decoding
    case offline
    case timeout

    var errorDescription: String? {
        switch self {
        case .notConfigured: "Save the snapshot URL and read API key first."
        case .invalidURL: "The snapshot URL is not valid."
        case .unauthorized: "The snapshot app rejected the read API key."
        case .http(let code): "The snapshot app returned HTTP \(code)."
        case .decoding: "The snapshot JSON could not be read."
        case .offline: "No network. Showing the last snapshot saved on this iPhone."
        case .timeout: "Timed out waiting for a newer snapshot."
        }
    }
}

enum NetworkMonitor {
    static func isOnline() async -> Bool {
        await withCheckedContinuation { continuation in
            let monitor = NWPathMonitor()
            let queue = DispatchQueue(label: "banking.network")
            monitor.pathUpdateHandler = { path in
                monitor.cancel()
                continuation.resume(returning: path.status == .satisfied)
            }
            monitor.start(queue: queue)
        }
    }
}

struct SnapshotClient {
    var session: URLSession = .shared

    func fetchSnapshot() async throws -> BankingSnapshot {
        guard KeychainStore.isConfigured,
              let urlString = KeychainStore.snapshotURL,
              let apiKey = KeychainStore.apiKey else {
            throw SnapshotClientError.notConfigured
        }
        guard await NetworkMonitor.isOnline() else {
            throw SnapshotClientError.offline
        }
        let url = try snapshotEndpoint(from: urlString)
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(apiKey, forHTTPHeaderField: "x-cursor-app-token")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 20

        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 401 || status == 403 {
            throw SnapshotClientError.unauthorized
        }
        guard (200..<300).contains(status) else {
            throw SnapshotClientError.http(status)
        }
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(BankingSnapshot.self, from: data)
        } catch {
            throw SnapshotClientError.decoding
        }
    }

    func requestRefresh() async {
        guard let urlString = KeychainStore.snapshotURL,
              let apiKey = KeychainStore.apiKey,
              let url = try? refreshEndpoint(from: urlString) else {
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-cursor-app-token")
        request.timeoutInterval = 15
        _ = try? await session.data(for: request)
    }

    private func snapshotEndpoint(from raw: String) throws -> URL {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var components = URLComponents(string: trimmed), components.scheme != nil else {
            throw SnapshotClientError.invalidURL
        }
        let path = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if path.isEmpty {
            components.path = "/api/snapshot"
        } else if !path.hasSuffix("api/snapshot") {
            components.path = "/" + path + "/api/snapshot"
        }
        guard let url = components.url else { throw SnapshotClientError.invalidURL }
        return url
    }

    private func refreshEndpoint(from raw: String) throws -> URL {
        let snapshot = try snapshotEndpoint(from: raw)
        guard var components = URLComponents(url: snapshot, resolvingAgainstBaseURL: false) else {
            throw SnapshotClientError.invalidURL
        }
        components.path = components.path.replacingOccurrences(of: "/api/snapshot", with: "/api/refresh")
        guard let url = components.url else { throw SnapshotClientError.invalidURL }
        return url
    }
}
