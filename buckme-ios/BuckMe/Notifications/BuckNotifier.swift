import Foundation
import UIKit
import UserNotifications

@MainActor
final class BuckNotifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = BuckNotifier()

    private weak var store: BuckStore?

    func attach(store: BuckStore) {
        self.store = store
        UNUserNotificationCenter.current().delegate = self
    }

    func requestPermissionIfNeeded(store: BuckStore) {
        guard !store.askedNotificationPermission else { return }
        store.markPermissionAsked()
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    func deliver(_ alert: BuckAlert) {
        let content = UNMutableNotificationContent()
        content.title = alert.title
        content.body = alert.body
        content.sound = .default
        content.badge = NSNumber(value: store?.unreadAlertCount ?? 1)
        let request = UNNotificationRequest(
            identifier: alert.id.uuidString,
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    func updateBadge(_ count: Int) {
        UNUserNotificationCenter.current().setBadgeCount(count)
    }

    func sync(with store: BuckStore) {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        guard store.alertsEnabled, store.simulatedAlertsEnabled else {
            store.replaceScheduledAlerts([])
            return
        }

        let people = store.peopleContacts
        guard !people.isEmpty else { return }
        let amounts = [40.0, 75, 120, 250, 80]
        let notes = ["Night ride split", "Studio cut", "Boat fuel", "Neon jacket", "Family help"]
        var scheduled: [ScheduledAlert] = []

        for index in 1...4 {
            let contact = people[index % people.count]
            let incomingPayment = index % 2 == 0
            let amount = amounts[index % amounts.count]
            let note = notes[index % notes.count]
            let fireDate = Date().addingTimeInterval(store.alertFrequency.interval * Double(index))
            let item = ScheduledAlert(
                id: UUID(),
                fireDate: fireDate,
                contactName: contact.name,
                amount: amount,
                note: note,
                incomingPayment: incomingPayment,
                applied: false
            )
            scheduled.append(item)

            let content = UNMutableNotificationContent()
            content.title = "BuckMe"
            content.body = incomingPayment
                ? "\(contact.name) sent you \(MoneyFormat.string(amount))"
                : "\(contact.name) requested \(MoneyFormat.string(amount))"
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: max(fireDate.timeIntervalSinceNow, 5),
                repeats: false
            )
            let request = UNNotificationRequest(
                identifier: "sim-\(item.id.uuidString)",
                content: content,
                trigger: trigger
            )
            UNUserNotificationCenter.current().add(request)
        }

        store.replaceScheduledAlerts(scheduled)
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .badge]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        await MainActor.run {
            NotificationCenter.default.post(name: .buckMeOpenAlerts, object: nil)
        }
    }
}

extension Notification.Name {
    static let buckMeOpenAlerts = Notification.Name("buckme.openAlerts")
}
