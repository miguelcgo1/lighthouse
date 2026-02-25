import Foundation
import EventKit

final class AppleCalendarService {
    static let shared = AppleCalendarService()
    
    private let eventStore = EKEventStore()
    private let calendarName = "Lighthouse"
    
    private init() {}
    
    var isAuthorized: Bool {
        EKEventStore.authorizationStatus(for: .event) == .fullAccess
    }
    
    func requestAccess() async -> Bool {
        do {
            return try await eventStore.requestFullAccessToEvents()
        } catch {
            return false
        }
    }
    
    func findOrCreateCalendar() -> String? {
        // Find existing
        if let existing = eventStore.calendars(for: .event).first(where: { $0.title == calendarName }) {
            return existing.calendarIdentifier
        }
        
        // Create new
        let calendar = EKCalendar(for: .event, eventStore: eventStore)
        calendar.title = calendarName
        
        // Use iCloud or local source
        if let source = eventStore.sources.first(where: { $0.sourceType == .calDAV }) {
            calendar.source = source
        } else if let source = eventStore.sources.first(where: { $0.sourceType == .local }) {
            calendar.source = source
        } else {
            return nil
        }
        
        do {
            try eventStore.saveCalendar(calendar, commit: true)
            return calendar.calendarIdentifier
        } catch {
            return nil
        }
    }
    
    func createEvent(
        title: String,
        description: String,
        startDate: Date,
        durationMinutes: Int = 60,
        categoryName: String,
        calendarId: String
    ) -> Bool {
        guard let calendar = eventStore.calendar(withIdentifier: calendarId) else {
            return false
        }
        
        let event = EKEvent(eventStore: eventStore)
        event.title = title
        event.notes = description
        event.startDate = startDate
        event.endDate = Calendar.current.date(byAdding: .minute, value: durationMinutes, to: startDate)
        event.calendar = calendar
        
        do {
            try eventStore.save(event, span: .thisEvent)
            return true
        } catch {
            return false
        }
    }
}
