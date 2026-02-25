import Foundation
import SwiftData
import SwiftUI

@Model
final class Entry {
    var id: UUID
    var timestamp: Date
    var rawText: String
    var summary: String?
    var calendarTitle: String?
    var categoryName: String
    var categoryColor: String
    var durationMinutes: Int = 60
    var isSyncedToCalendar: Bool
    var isProcessedByLLM: Bool
    
    init(
        timestamp: Date,
        rawText: String,
        summary: String? = nil,
        calendarTitle: String? = nil,
        categoryName: String = "Work",
        categoryColor: String = "blue",
        durationMinutes: Int = 60,
        isSyncedToCalendar: Bool = false,
        isProcessedByLLM: Bool = false
    ) {
        self.id = UUID()
        self.timestamp = timestamp
        self.rawText = rawText
        self.summary = summary
        self.calendarTitle = calendarTitle
        self.categoryName = categoryName
        self.categoryColor = categoryColor
        self.durationMinutes = durationMinutes
        self.isSyncedToCalendar = isSyncedToCalendar
        self.isProcessedByLLM = isProcessedByLLM
    }
    
    var endDate: Date {
        Calendar.current.date(byAdding: .minute, value: durationMinutes, to: timestamp) ?? timestamp
    }
    
    var durationHours: Double {
        Double(durationMinutes) / 60.0
    }
    
    var formattedDuration: String {
        if durationMinutes >= 60 {
            let h = durationMinutes / 60
            let m = durationMinutes % 60
            return m > 0 ? "\(h)h \(m)m" : "\(h)h"
        }
        return "\(durationMinutes)m"
    }
    
    var hourBlock: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return "\(formatter.string(from: timestamp)) - \(formatter.string(from: endDate))"
    }
    
    var color: Color {
        switch categoryColor {
        case "blue": return .blue
        case "purple": return .purple
        case "green": return .green
        case "orange": return .orange
        case "yellow": return .yellow
        case "pink": return .pink
        case "red": return .red
        case "cyan": return .cyan
        default: return .gray
        }
    }
}
