import Foundation
import SwiftData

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
    var notificationFrequencyMinutes: Int
    var isAppleCalendarConnected: Bool
    var isGoogleCalendarConnected: Bool
    var appleCalendarId: String?
    var googleCalendarId: String?
    @Relationship(deleteRule: .cascade) var quietBlocks: [QuietBlock]
    
    init(
        startHour: Int = 6,
        endHour: Int = 23,
        isNotificationsEnabled: Bool = false,
        notificationFrequencyMinutes: Int = 60,
        isAppleCalendarConnected: Bool = false,
        isGoogleCalendarConnected: Bool = false,
        appleCalendarId: String? = nil,
        googleCalendarId: String? = nil,
        quietBlocks: [QuietBlock] = []
    ) {
        self.id = UUID()
        self.startHour = startHour
        self.endHour = endHour
        self.isNotificationsEnabled = isNotificationsEnabled
        self.notificationFrequencyMinutes = notificationFrequencyMinutes
        self.isAppleCalendarConnected = isAppleCalendarConnected
        self.isGoogleCalendarConnected = isGoogleCalendarConnected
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
    
    static let frequencyOptions: [(label: String, minutes: Int)] = [
        ("15 min", 15),
        ("30 min", 30),
        ("45 min", 45),
        ("1 hour", 60),
        ("90 min", 90),
        ("2 hours", 120),
        ("3 hours", 180)
    ]
}
