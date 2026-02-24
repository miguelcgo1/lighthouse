import Foundation
import SwiftData

@Model
final class Entry {
    var id: UUID
    var timestamp: Date
    var rawText: String
    var summary: String?
    var calendarTitle: String?
    var category: Category
    var isSyncedToCalendar: Bool
    var isProcessedByLLM: Bool
    
    init(
        timestamp: Date,
        rawText: String,
        summary: String? = nil,
        calendarTitle: String? = nil,
        category: Category = .work,
        isSyncedToCalendar: Bool = false,
        isProcessedByLLM: Bool = false
    ) {
        self.id = UUID()
        self.timestamp = timestamp
        self.rawText = rawText
        self.summary = summary
        self.calendarTitle = calendarTitle
        self.category = category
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
}

enum Category: String, Codable, CaseIterable {
    case work = "Work"
    case sideProjects = "Side Projects"
    case selfDevelopment = "Self Development"
    case fitnessHealth = "Fitness & Health"
    case friendsFamily = "Friends & Family"
    case girlfriend = "Girlfriend"
    
    var color: String {
        switch self {
        case .work: return "blue"
        case .sideProjects: return "purple"
        case .selfDevelopment: return "green"
        case .fitnessHealth: return "orange"
        case .friendsFamily: return "yellow"
        case .girlfriend: return "pink"
        }
    }
    
    var systemColor: String {
        switch self {
        case .work: return "systemBlue"
        case .sideProjects: return "systemPurple"
        case .selfDevelopment: return "systemGreen"
        case .fitnessHealth: return "systemOrange"
        case .friendsFamily: return "systemYellow"
        case .girlfriend: return "systemPink"
        }
    }
}
