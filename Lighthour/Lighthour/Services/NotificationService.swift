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
    
    func scheduleNotifications(startHour: Int, endHour: Int, frequency: Int, quietBlocks: [QuietBlock]) {
        cancelAllNotifications()
        
        var hour = startHour
        while hour <= endHour {
            if !isQuietHour(hour, quietBlocks: quietBlocks) {
                scheduleNotification(for: hour)
            }
            hour += frequency
        }
    }
    
    private func isQuietHour(_ hour: Int, quietBlocks: [QuietBlock]) -> Bool {
        for block in quietBlocks {
            if hour >= block.startHour && hour < block.endHour {
                return true
            }
        }
        return false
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
