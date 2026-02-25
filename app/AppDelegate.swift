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
        
        // Get categories
        let categoriesDescriptor = FetchDescriptor<CustomCategory>(sortBy: [SortDescriptor(\.sortOrder)])
        let categories = (try? context.fetch(categoriesDescriptor)) ?? []
        
        let entry = Entry(timestamp: entryTime, rawText: rawText)
        context.insert(entry)
        
        if let result = await LLMService.shared.processEntry(rawText: rawText, categories: categories) {
            entry.summary = result.summary
            entry.categoryName = result.categoryName
            if let cat = categories.first(where: { $0.name == result.categoryName }) {
                entry.categoryColor = cat.colorName
            }
            entry.calendarTitle = result.calendarTitle
            entry.durationMinutes = result.durationMinutes
            entry.isProcessedByLLM = true
        }
        
        try? context.save()
        
        WidgetDataManager.shared.refreshWidget(from: context)
        await syncToCalendar(entry: entry, context: context)
    }
    
    @MainActor
    private func syncToCalendar(entry: Entry, context: ModelContext) async {
        let settingsDescriptor = FetchDescriptor<Settings>()
        
        guard let settings = try? context.fetch(settingsDescriptor).first else {
            return
        }
        
        var synced = false
        
        if settings.isAppleCalendarConnected, let calendarId = settings.appleCalendarId {
            let success = AppleCalendarService.shared.createEvent(
                title: entry.calendarTitle ?? entry.rawText,
                description: "\(entry.summary ?? "")\n\nOriginal: \(entry.rawText)",
                startDate: entry.timestamp,
                durationMinutes: entry.durationMinutes,
                categoryName: entry.categoryName,
                calendarId: calendarId
            )
            if success { synced = true }
        }
        
        if settings.isGoogleCalendarConnected, let calendarId = settings.googleCalendarId {
            let success = await GoogleCalendarService.shared.createEvent(
                title: entry.calendarTitle ?? entry.rawText,
                description: "\(entry.summary ?? "")\n\nOriginal: \(entry.rawText)",
                startDate: entry.timestamp,
                durationMinutes: entry.durationMinutes,
                categoryName: entry.categoryName,
                calendarId: calendarId
            )
            if success { synced = true }
        }
        
        if synced {
            entry.isSyncedToCalendar = true
            try? context.save()
        }
    }
}
