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
    
    func scheduleNotifications(startHour: Int, endHour: Int, frequencyMinutes: Int, quietBlocks: [QuietBlock]) {
        cancelAllNotifications()
        
        // Calculate all notification times based on minute intervals
        let calendar = Calendar.current
        let today = Date()
        
        // Start from startHour:00
        guard var currentTime = calendar.date(bySettingHour: startHour, minute: 0, second: 0, of: today) else { return }
        let endTime = calendar.date(bySettingHour: endHour, minute: 59, second: 59, of: today)!
        
        var notificationIndex = 0
        while currentTime <= endTime {
            let hour = calendar.component(.hour, from: currentTime)
            let minute = calendar.component(.minute, from: currentTime)
            
            if !isQuietHour(hour, quietBlocks: quietBlocks) {
                scheduleNotification(hour: hour, minute: minute, index: notificationIndex)
                notificationIndex += 1
            }
            
            currentTime = calendar.date(byAdding: .minute, value: frequencyMinutes, to: currentTime)!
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
    
    private func scheduleNotification(hour: Int, minute: Int, index: Int) {
        let content = UNMutableNotificationContent()
        content.title = "What did you do?"
        content.body = "Tap to log your time"
        content.sound = .default
        content.categoryIdentifier = categoryIdentifier
        
        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(
            identifier: "prompt-\(index)-\(hour)-\(minute)",
            content: content,
            trigger: trigger
        )
        
        center.add(request)
    }
    
    func cancelAllNotifications() {
        center.removeAllPendingNotificationRequests()
    }
}
