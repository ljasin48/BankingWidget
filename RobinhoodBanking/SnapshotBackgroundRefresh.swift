import BackgroundTasks
import Foundation

enum SnapshotBackgroundRefresh {
    static let identifier = "com.loganjasin.RobinhoodBanking.snapshot-refresh"
    static let interval: TimeInterval = 15 * 60

    static func register() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: nil) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            handle(refreshTask)
        }
    }

    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: interval)
        BGTaskScheduler.shared.submitTaskRequest(request) { _ in }
    }

    private static func handle(_ task: BGAppRefreshTask) {
        schedule()
        let work = Task {
            let success = await SnapshotSync.fetchAndCache()
            task.setTaskCompleted(success: success)
        }
        task.expirationHandler = {
            work.cancel()
        }
    }
}
