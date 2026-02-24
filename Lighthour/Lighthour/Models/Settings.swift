import Foundation
import SwiftData

enum CalendarType: String, Codable {
    case none
    case apple
    case google
}

@Model
final class Settings {
    var id: UUID
    var startHour: Int
    var endHour: Int
    var isNotificationsEnabled: Bool
    var calendarType: CalendarType
    var appleCalendarId: String?
    var googleCalendarId: String?
    
    init(
        startHour: Int = 6,
        endHour: Int = 23,
        isNotificationsEnabled: Bool = false,
        calendarType: CalendarType = .none,
        appleCalendarId: String? = nil,
        googleCalendarId: String? = nil
    ) {
        self.id = UUID()
        self.startHour = startHour
        self.endHour = endHour
        self.isNotificationsEnabled = isNotificationsEnabled
        self.calendarType = calendarType
        self.appleCalendarId = appleCalendarId
        self.googleCalendarId = googleCalendarId
    }
    
    var trackingHours: [Int] {
        Array(startHour...endHour)
    }
}
