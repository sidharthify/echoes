// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

// a heading in the list of chats, with the chats under it.
struct Period: Equatable, Identifiable {
    let title: String
    var chats: [Chat]

    var id: String {
        title
    }
}

extension [Chat] {
    // expects the newest chat first, which is how the store keeps them.
    func byPeriod(now: Date = .now, calendar: Calendar = .current) -> [Period] {
        let pinned = filter { $0.isPinned == true }
        let start = pinned.isEmpty ? [] : [Period(title: "Pinned", chats: pinned)]
        let limits = [
            (title: "Today", days: 0),
            (title: "Yesterday", days: 1),
            (title: "Previous 7 days", days: 7),
            (title: "Previous 30 days", days: 30),
        ]
        let today = calendar.startOfDay(for: now)
        return filter { $0.isPinned != true }.reduce(into: start) { periods, chat in
            let day = calendar.startOfDay(for: chat.updated)
            let age = calendar.dateComponents([.day], from: day, to: today).day ?? 0
            let title = limits.first { age <= $0.days }?.title ?? "Older"
            if periods.last?.title == title {
                periods[periods.count - 1].chats.append(chat)
            } else {
                periods.append(Period(title: title, chats: [chat]))
            }
        }
    }
}
