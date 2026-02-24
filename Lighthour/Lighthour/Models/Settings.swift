import Foundation
import SwiftData

enum CalendarType: String, Codable {
    case none
    case apple
    case google
}

@Model
final class QuietBlock {
    var id: UUID
    var startHour: Int
    var endHour: Int
    
    init(startHour: Int, endHour: Int) {
        self.id = UUID()
        self.startHour = startHour
        self.endHour = endHour
    }
}

@Model
final class Settings {
    var id: UUID
    var startHour: Int
    var endHour: Int
    var isNotificationsEnabled: Bool
    var notificationFrequency: Int
    var calendarType: CalendarType
    var appleCalendarId: String?
    var googleCalendarId: String?
    @Relationship(deleteRule: .cascade) var quietBlocks: [QuietBlock]
    
    init(
        startHour: Int = 6,
        endHour: Int = 23,
        isNotificationsEnabled: Bool = false,
        notificationFrequency: Int = 1,
        calendarType: CalendarType = .none,
        appleCalendarId: String? = nil,
        googleCalendarId: String? = nil,
        quietBlocks: [QuietBlock] = []
    ) {
        self.id = UUID()
        self.startHour = startHour
        self.endHour = endHour
        self.isNotificationsEnabled = isNotificationsEnabled
        self.notificationFrequency = notificationFrequency
        self.calendarType = calendarType
        self.appleCalendarId = appleCalendarId
        self.googleCalendarId = googleCalendarId
        self.quietBlocks = quietBlocks
    }
    
    var trackingHours: [Int] {
        Array(startHour...endHour)
    }
    
    func isQuietHour(_ hour: Int) -> Bool {
        for block in quietBlocks {
            if hour >= block.startHour && hour < block.endHour {
                return true
            }
        }
        return false
    }
}
