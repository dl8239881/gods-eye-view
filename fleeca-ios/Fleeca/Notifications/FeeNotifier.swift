import Foundation
import UIKit
import UserNotifications

final class FeeNotifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = FeeNotifier()

    var onForegroundNotification: ((UNNotification) -> Void)?
    var onOpenedNotification: ((UNNotificationResponse) -> Void)?

    func configure() {
        UNUserNotificationCenter.current().delegate = self
    }

    func requestPermission(completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                completion?(granted)
            }
        }
    }

    func authorizationStatus(completion: @escaping (UNAuthorizationStatus) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                completion(settings.authorizationStatus)
            }
        }
    }

    func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    func post(title: String, body: String, badge: Int, identifier: String = UUID().uuidString, delay: TimeInterval = 0.35) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.badge = NSNumber(value: badge)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(delay, 0.2), repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }

    func scheduleIncoming(events: [(id: String, title: String, body: String, delay: TimeInterval, badge: Int)]) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: (0..<12).map { "fleeca.incoming.\($0)" }
        )
        for event in events {
            post(title: event.title, body: event.body, badge: event.badge, identifier: event.id, delay: event.delay)
        }
    }

    func cancelIncoming() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: (0..<12).map { "fleeca.incoming.\($0)" }
        )
    }

    func setBadge(_ count: Int) {
        UNUserNotificationCenter.current().setBadgeCount(count)
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        onForegroundNotification?(notification)
        completionHandler([.banner, .sound, .list, .badge])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        onOpenedNotification?(response)
        completionHandler()
    }
}
