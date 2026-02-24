import Foundation
import SwiftData

@Model
final class JournalEntry {
    var id: UUID
    var title: String
    var content: String
    var createdAt: Date
    var updatedAt: Date
    var mediaAttachments: [String]
    
    init(
        title: String = "",
        content: String = "",
        mediaAttachments: [String] = []
    ) {
        self.id = UUID()
        self.title = title
        self.content = content
        self.createdAt = Date()
        self.updatedAt = Date()
        self.mediaAttachments = mediaAttachments
    }
    
    var displayTitle: String {
        if !title.isEmpty {
            return title
        }
        let firstLine = content.components(separatedBy: .newlines).first ?? ""
        if firstLine.isEmpty {
            return "Untitled"
        }
        return String(firstLine.prefix(50))
    }
    
    var mediaDirectory: URL {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsPath.appendingPathComponent("Journal/\(id.uuidString)", isDirectory: true)
    }
    
    func addMedia(filename: String) {
        if !mediaAttachments.contains(filename) {
            mediaAttachments.append(filename)
            updatedAt = Date()
        }
    }
    
    func removeMedia(filename: String) {
        mediaAttachments.removeAll { $0 == filename }
        updatedAt = Date()
        
        // Delete file
        let fileURL = mediaDirectory.appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: fileURL)
    }
}
