// SPDX-License-Identifier: GPL-3.0-or-later

import BackgroundTasks
import UIKit

// keeps a reply coming in after the user leaves the app. iOS shows how it's going on the lock
// screen, where it can be cancelled too.
@MainActor
final class BackgroundTime {
    private var long: BGContinuedProcessingTask?
    private var short = UIBackgroundTaskIdentifier.invalid
    private var isOver = false
    // called when iOS or the user puts an end to it.
    var expired: () -> Void = {}

    // every reply needs its own name, the prefix is listed in Info.plist.
    init(title: String) {
        // about 30 seconds, for when iOS has no room for the long kind.
        short = UIApplication.shared.beginBackgroundTask { [weak self] in
            if let self, long == nil {
                expired()
            }
        }

        let name = "com.sidharthify.Echoes.reply.\(UUID().uuidString)"
        BGTaskScheduler.shared.register(forTaskWithIdentifier: name, using: .main) { task in
            MainActor.assumeIsolated {
                self.start(task)
            }
        }
        let request = BGContinuedProcessingTaskRequest(
            identifier: name, title: title, subtitle: "Waiting for the model")
        request.strategy = .fail
        try? BGTaskScheduler.shared.submit(request)
    }

    // nobody knows how long a reply gets, so this only ever closes in on the end.
    func update(words: Int, status: String) {
        guard let long else {
            return
        }
        long.progress.completedUnitCount = Int64(1000 * (1 - exp(-Double(words) / 400)))
        long.updateTitle(long.title, subtitle: status)
    }

    func end() {
        isOver = true
        expired = {}
        long?.setTaskCompleted(success: true)
        long = nil
        UIApplication.shared.endBackgroundTask(short)
    }

    private func start(_ task: BGTask) {
        guard !isOver, let task = task as? BGContinuedProcessingTask else {
            task.setTaskCompleted(success: true)
            return
        }
        task.progress.totalUnitCount = 1000
        task.expirationHandler = {
            Task { @MainActor in
                self.expired()
            }
        }
        long = task
    }
}
