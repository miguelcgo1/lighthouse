import Foundation
import SwiftData
import SwiftUI

@Model
final class CustomCategory {
    var id: UUID
    var name: String
    var colorName: String
    var sortOrder: Int
    
    init(name: String, colorName: String = "gray", sortOrder: Int = 0) {
        self.id = UUID()
        self.name = name
        self.colorName = colorName
        self.sortOrder = sortOrder
    }
    
    var color: Color {
        switch colorName {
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
    
    static let availableColors = ["blue", "purple", "green", "orange", "yellow", "pink", "red", "cyan"]
    
    static func defaultCategories() -> [CustomCategory] {
        [
            CustomCategory(name: "Work", colorName: "blue", sortOrder: 0),
            CustomCategory(name: "Side Projects", colorName: "purple", sortOrder: 1),
            CustomCategory(name: "Self Development", colorName: "green", sortOrder: 2),
            CustomCategory(name: "Fitness & Health", colorName: "orange", sortOrder: 3),
            CustomCategory(name: "Friends & Family", colorName: "yellow", sortOrder: 4),
            CustomCategory(name: "Girlfriend", colorName: "pink", sortOrder: 5)
        ]
    }
}
