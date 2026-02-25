import Foundation
import SwiftData

final class LLMService {
    static let shared = LLMService()
    
    private let baseURL = "https://api.anthropic.com/v1/messages"
    
    private init() {}
    
    struct LLMResponse {
        let summary: String
        let categoryName: String
        let calendarTitle: String
        let durationMinutes: Int
    }
    
    struct ToolCall {
        let name: String
        let parameters: [String: Any]
    }
    
    func processEntry(rawText: String, categories: [CustomCategory]) async -> LLMResponse? {
        let apiKey = Config.claudeAPIKey
        guard !apiKey.isEmpty, apiKey != "YOUR_API_KEY_HERE" else {
            return nil
        }
        
        let categoryNames = categories.map { $0.name }.joined(separator: ", ")
        
        let prompt = """
        The user logged what they did recently: "\(rawText)"
        
        Look for any mention of how long the activity took (e.g. "for 15 minutes", "spent 2 hours", "half an hour"). If the user mentions a duration, use it. If no duration is mentioned, default to 60 minutes.
        
        Respond with JSON only, no other text:
        {
          "summary": "1-2 sentence summary of the activity",
          "category": "exactly one of: \(categoryNames)",
          "calendarTitle": "3-6 word title for calendar",
          "durationMinutes": <integer, one of: 15, 30, 45, 60, 90, 120, 180>
        }
        """
        
        let body: [String: Any] = [
            "model": "claude-sonnet-4-20250514",
            "max_tokens": 256,
            "messages": [
                ["role": "user", "content": prompt]
            ]
        ]
        
        guard let result = await callAPI(body: body, apiKey: apiKey) else {
            return nil
        }
        
        return parseProcessResponse(result, categories: categories)
    }
    
    func chat(query: String, entries: [Entry], categories: [CustomCategory], journalEntries: [JournalEntry] = []) async -> ChatResponse {
        let apiKey = Config.claudeAPIKey
        guard !apiKey.isEmpty, apiKey != "YOUR_API_KEY_HERE" else {
            return ChatResponse(message: "API key not configured.", toolCall: nil)
        }
        
        let entriesText = entries.prefix(100).enumerated().map { index, entry in
            let formatter = DateFormatter()
            formatter.dateFormat = "EEE MMM d HH:mm"
            return "[\(index)] \(formatter.string(from: entry.timestamp)) (\(entry.formattedDuration)) | \(entry.categoryName): \(entry.summary ?? entry.rawText)"
        }.joined(separator: "\n")
        
        let journalText = journalEntries.prefix(50).map { entry in
            let formatter = DateFormatter()
            formatter.dateFormat = "EEE MMM d"
            let title = entry.displayTitle
            let preview = String(entry.content.prefix(200))
            let mediaCount = entry.mediaAttachments.count
            let mediaInfo = mediaCount > 0 ? " [\(mediaCount) media attachments]" : ""
            return "- \(formatter.string(from: entry.createdAt)): \"\(title)\"\(mediaInfo)\n  \(preview)"
        }.joined(separator: "\n\n")
        
        let categoryNames = categories.map { $0.name }.joined(separator: ", ")
        
        let prompt = """
        You are a time tracking and journaling assistant. Here is the user's data:
        
        TIME ENTRIES (with index numbers):
        \(entriesText.isEmpty ? "No time entries yet." : entriesText)
        
        JOURNAL ENTRIES:
        \(journalText.isEmpty ? "No journal entries yet." : journalText)
        
        Available categories: \(categoryNames)
        
        User: \(query)
        
        If the user wants to edit a time entry, respond with JSON:
        {"action": "edit", "index": <entry_index>, "newCategory": "<category_name>", "newText": "<optional_new_text>"}
        
        If the user wants to delete a time entry, respond with JSON:
        {"action": "delete", "index": <entry_index>}
        
        Otherwise, just respond with a helpful text answer about their time data or journal entries. You can reference and discuss their journal entries, provide insights, or answer questions about their recorded thoughts and activities.
        """
        
        let body: [String: Any] = [
            "model": "claude-sonnet-4-20250514",
            "max_tokens": 1024,
            "messages": [
                ["role": "user", "content": prompt]
            ]
        ]
        
        guard let result = await callAPI(body: body, apiKey: apiKey) else {
            return ChatResponse(message: "Failed to get response. Check your API key.", toolCall: nil)
        }
        
        return parseChatResponse(result)
    }
    
    private func callAPI(body: [String: Any], apiKey: String) async -> String? {
        var request = URLRequest(url: URL(string: baseURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let content = json["content"] as? [[String: Any]],
                  let text = content.first?["text"] as? String else {
                return nil
            }
            
            return text
        } catch {
            return nil
        }
    }
    
    private func parseProcessResponse(_ text: String, categories: [CustomCategory]) -> LLMResponse? {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let summary = json["summary"] as? String,
              let categoryStr = json["category"] as? String,
              let calendarTitle = json["calendarTitle"] as? String else {
            return nil
        }
        
        let categoryName = categories.first { $0.name.lowercased() == categoryStr.lowercased() }?.name ?? categories.first?.name ?? "Work"
        
        let validDurations = [15, 30, 45, 60, 90, 120, 180]
        var duration = 60
        if let raw = json["durationMinutes"] as? Int, validDurations.contains(raw) {
            duration = raw
        } else if let raw = json["durationMinutes"] as? Double {
            let rounded = Int(raw)
            if let closest = validDurations.min(by: { abs($0 - rounded) < abs($1 - rounded) }) {
                duration = closest
            }
        }
        
        return LLMResponse(summary: summary, categoryName: categoryName, calendarTitle: calendarTitle, durationMinutes: duration)
    }
    
    private func parseChatResponse(_ text: String) -> ChatResponse {
        // Try to parse as JSON action
        if let data = text.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let action = json["action"] as? String {
            
            let toolCall = ToolCall(name: action, parameters: json)
            
            switch action {
            case "edit":
                if let index = json["index"] as? Int {
                    return ChatResponse(message: "Editing entry \(index)...", toolCall: toolCall)
                }
            case "delete":
                if let index = json["index"] as? Int {
                    return ChatResponse(message: "Deleting entry \(index)...", toolCall: toolCall)
                }
            default:
                break
            }
        }
        
        return ChatResponse(message: text, toolCall: nil)
    }
}

struct ChatResponse {
    let message: String
    let toolCall: LLMService.ToolCall?
}
