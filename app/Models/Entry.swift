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
    var isSyncedToCalendar: Bool
    var isProcessedByLLM: Bool
    
    init(
        timestamp: Date,
        rawText: String,
        summary: String? = nil,
        calendarTitle: String? = nil,
        categoryName: String = "Work",
        categoryColor: String = "blue",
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
        self.isSyncedToCalendar = isSyncedToCalendar
        self.isProcessedByLLM = isProcessedByLLM
    }
    
    var hourBlock: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:00 a"
        let start = Calendar.current.date(bySettingHour: Calendar.current.component(.hour, from: timestamp), minute: 0, second: 0, of: timestamp)!
        let end = Calendar.current.date(byAdding: .hour, value: 1, to: start)!
        return "\(formatter.string(from: start)) - \(formatter.string(from: end))"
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
