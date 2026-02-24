import Foundation
import UserNotifications

final class NotificationService {
    static let shared = NotificationService()
    
    private let center = UNUserNotificationCenter.current()
    private let categoryIdentifier = "HOURLY_PROMPT"
    private let actionIdentifier = "RESPOND_ACTION"
    
    private init() {
        setupCategories()
    }
    
    private func setupCategories() {
        let respondAction = UNTextInputNotificationAction(
            identifier: actionIdentifier,
            title: "Respond",
            options: [],
            textInputButtonTitle: "Submit",
            textInputPlaceholder: "What did you do?"
        )
        
        let category = UNNotificationCategory(
            identifier: categoryIdentifier,
            actions: [respondAction],
            intentIdentifiers: [],
            options: []
        )
        
        center.setNotificationCategories([category])
    }
    
    func requestPermission(completion: @escaping (Bool) -> Void) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
    }
    
    func scheduleHourlyNotifications(startHour: Int, endHour: Int) {
        cancelAllNotifications()
        
        for hour in startHour...endHour {
            scheduleNotification(for: hour)
        }
    }
    
    private func scheduleNotification(for hour: Int) {
        let content = UNMutableNotificationContent()
        content.title = "What did you do?"
        content.body = "Tap to log the last hour"
        content.sound = .default
        content.categoryIdentifier = categoryIdentifier
        
        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(
            identifier: "hourly-\(hour)",
            content: content,
            trigger: trigger
        )
        
        center.add(request)
    }
    
    func cancelAllNotifications() {
        center.removeAllPendingNotificationRequests()
    }
}
