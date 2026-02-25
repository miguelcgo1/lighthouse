import Foundation

struct WidgetEntryData: Codable {
    let categoryName: String
    let categoryColor: String
    let minutes: Int
    
    var formattedTime: String {
        if minutes >= 60 {
            let h = minutes / 60
            let m = minutes % 60
            return m > 0 ? "\(h)h \(m)m" : "\(h)h"
        }
        return "\(minutes)m"
    }
}

struct WidgetData: Codable {
    let totalMinutes: Int
    let entries: [WidgetEntryData]
    let lastUpdated: Date
    
    var formattedTotal: String {
        if totalMinutes >= 60 {
            let h = totalMinutes / 60
            let m = totalMinutes % 60
            return m > 0 ? "\(h)h \(m)m" : "\(h)h"
        }
        return "\(totalMinutes)m"
    }
    
    static let empty = WidgetData(totalMinutes: 0, entries: [], lastUpdated: Date())
}

class WidgetDataManager {
    static let shared = WidgetDataManager()
    static let appGroupIdentifier = "group.com.mglezfdez.lighthouse"
    
    private let fileName = "widget_data.json"
    
    private var sharedContainerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupIdentifier)
    }
    
    private var fileURL: URL? {
        sharedContainerURL?.appendingPathComponent(fileName)
    }
    
    func save(_ data: WidgetData) {
        guard let url = fileURL else { return }
        
        do {
            let encoded = try JSONEncoder().encode(data)
            try encoded.write(to: url)
        } catch {
            print("Failed to save widget data: \(error)")
        }
    }
    
    func load() -> WidgetData {
        guard let url = fileURL,
              FileManager.default.fileExists(atPath: url.path) else {
            return .empty
        }
        
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(WidgetData.self, from: data)
        } catch {
            print("Failed to load widget data: \(error)")
            return .empty
        }
    }
    
    func updateFromEntries(_ entries: [(categoryName: String, categoryColor: String, minutes: Int)]) {
        let totalMinutes = entries.reduce(0) { $0 + $1.minutes }
        let widgetEntries = entries.map { WidgetEntryData(categoryName: $0.categoryName, categoryColor: $0.categoryColor, minutes: $0.minutes) }
        let data = WidgetData(totalMinutes: totalMinutes, entries: widgetEntries, lastUpdated: Date())
        save(data)
    }
}
