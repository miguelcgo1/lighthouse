import UIKit
import UserNotifications
import SwiftData

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    var modelContainer: ModelContainer?
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if let textResponse = response as? UNTextInputNotificationResponse {
            let text = textResponse.userText
            
            Task {
                await processEntry(rawText: text)
            }
        }
        
        completionHandler()
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
    
    @MainActor
    private func processEntry(rawText: String) async {
        guard let container = modelContainer else { return }
        
        let context = container.mainContext
        
        let calendar = Calendar.current
        let now = Date()
        let hour = calendar.component(.hour, from: now)
        let entryTime = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: now)!
        
        let entry = Entry(timestamp: entryTime, rawText: rawText)
        context.insert(entry)
        
        if let result = await LLMService.shared.processEntry(rawText: rawText) {
            entry.summary = result.summary
            entry.category = result.category
            entry.calendarTitle = result.calendarTitle
            entry.isProcessedByLLM = true
        }
        
        try? context.save()
        
        await syncToCalendar(entry: entry, context: context)
    }
    
    @MainActor
    private func syncToCalendar(entry: Entry, context: ModelContext) async {
        let settingsDescriptor = FetchDescriptor<Settings>()
        
        guard let settings = try? context.fetch(settingsDescriptor).first else {
            return
        }
        
        var success = false
        
        switch settings.calendarType {
        case .apple:
            if let calendarId = settings.appleCalendarId {
                success = AppleCalendarService.shared.createEvent(
                    title: entry.calendarTitle ?? entry.rawText,
                    description: "\(entry.summary ?? "")\n\nOriginal: \(entry.rawText)",
                    startDate: entry.timestamp,
                    category: entry.category,
                    calendarId: calendarId
                )
            }
        case .google:
            if let calendarId = settings.googleCalendarId {
                success = await GoogleCalendarService.shared.createEvent(
                    title: entry.calendarTitle ?? entry.rawText,
                    description: "\(entry.summary ?? "")\n\nOriginal: \(entry.rawText)",
                    startDate: entry.timestamp,
                    category: entry.category,
                    calendarId: calendarId
                )
            }
        case .none:
            return
        }
        
        if success {
            entry.isSyncedToCalendar = true
            try? context.save()
        }
    }
}
