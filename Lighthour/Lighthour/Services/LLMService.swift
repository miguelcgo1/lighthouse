import Foundation

final class LLMService {
    static let shared = LLMService()
    
    private let baseURL = "https://api.anthropic.com/v1/messages"
    
    private init() {}
    
    struct LLMResponse {
        let summary: String
        let category: Category
        let calendarTitle: String
    }
    
    func processEntry(rawText: String) async -> LLMResponse? {
        let apiKey = Config.claudeAPIKey
        guard !apiKey.isEmpty, apiKey != "YOUR_API_KEY_HERE" else {
            return nil
        }
        
        let categories = Category.allCases.map { $0.rawValue }.joined(separator: ", ")
        
        let prompt = """
        The user logged what they did in the last hour: "\(rawText)"
        
        Respond with JSON only, no other text:
        {
          "summary": "1-2 sentence summary of the activity",
          "category": "exactly one of: \(categories)",
          "calendarTitle": "3-6 word title for calendar"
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
        
        return parseResponse(result)
    }
    
    func chat(query: String, entries: [Entry]) async -> String {
        let apiKey = Config.claudeAPIKey
        guard !apiKey.isEmpty, apiKey != "YOUR_API_KEY_HERE" else {
            return "API key not configured."
        }
        
        let entriesText = entries.prefix(100).map { entry in
            let formatter = DateFormatter()
            formatter.dateFormat = "EEE HH:mm"
            return "[\(formatter.string(from: entry.timestamp))] \(entry.category.rawValue): \(entry.summary ?? entry.rawText)"
        }.joined(separator: "\n")
        
        let prompt = """
        Here are the user's time entries:
        
        \(entriesText.isEmpty ? "No entries yet." : entriesText)
        
        User question: \(query)
        
        Answer concisely based on the data above.
        """
        
        let body: [String: Any] = [
            "model": "claude-sonnet-4-20250514",
            "max_tokens": 1024,
            "messages": [
                ["role": "user", "content": prompt]
            ]
        ]
        
        guard let result = await callAPI(body: body, apiKey: apiKey) else {
            return "Failed to get response. Check your API key."
        }
        
        return result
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
    
    private func parseResponse(_ text: String) -> LLMResponse? {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: String],
              let summary = json["summary"],
              let categoryStr = json["category"],
              let calendarTitle = json["calendarTitle"] else {
            return nil
        }
        
        let category = Category.allCases.first { $0.rawValue.lowercased() == categoryStr.lowercased() } ?? .work
        
        return LLMResponse(summary: summary, category: category, calendarTitle: calendarTitle)
    }
}
