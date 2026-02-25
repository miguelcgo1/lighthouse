import Foundation
import AuthenticationServices

final class GoogleCalendarService: NSObject, ObservableObject {
    static let shared = GoogleCalendarService()
    
    @Published var isSignedIn: Bool = false
    private var accessToken: String?
    private var refreshToken: String?
    private let calendarName = "Lighthouse"
    
    // Configure these in Google Cloud Console
    private let clientId = "YOUR_GOOGLE_CLIENT_ID.apps.googleusercontent.com"
    private let redirectUri = "com.lighthour.app:/oauth2callback"
    private let scope = "https://www.googleapis.com/auth/calendar"
    
    private let accessTokenKey = "com.lighthour.google.accessToken"
    private let refreshTokenKey = "com.lighthour.google.refreshToken"
    
    override init() {
        super.init()
        loadStoredTokens()
    }
    
    private func loadStoredTokens() {
        accessToken = KeychainService.shared.getValue(forKey: accessTokenKey)
        refreshToken = KeychainService.shared.getValue(forKey: refreshTokenKey)
        isSignedIn = accessToken != nil
    }
    
    func getAuthURL() -> URL? {
        var components = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "redirect_uri", value: redirectUri),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: scope),
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "prompt", value: "consent")
        ]
        return components?.url
    }
    
    func handleCallback(url: URL) async -> Bool {
        guard let code = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "code" })?.value else {
            return false
        }
        
        return await exchangeCodeForTokens(code: code)
    }
    
    private func exchangeCodeForTokens(code: String) async -> Bool {
        let url = URL(string: "https://oauth2.googleapis.com/token")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        let body = [
            "code": code,
            "client_id": clientId,
            "redirect_uri": redirectUri,
            "grant_type": "authorization_code"
        ].map { "\($0.key)=\($0.value)" }.joined(separator: "&")
        
        request.httpBody = body.data(using: .utf8)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let accessToken = json["access_token"] as? String {
                self.accessToken = accessToken
                KeychainService.shared.saveValue(accessToken, forKey: accessTokenKey)
                
                if let refreshToken = json["refresh_token"] as? String {
                    self.refreshToken = refreshToken
                    KeychainService.shared.saveValue(refreshToken, forKey: refreshTokenKey)
                }
                
                await MainActor.run { self.isSignedIn = true }
                return true
            }
        } catch {}
        return false
    }
    
    func signOut() {
        accessToken = nil
        refreshToken = nil
        KeychainService.shared.deleteValue(forKey: accessTokenKey)
        KeychainService.shared.deleteValue(forKey: refreshTokenKey)
        isSignedIn = false
    }
    
    func createEvent(
        title: String,
        description: String,
        startDate: Date,
        durationMinutes: Int = 60,
        categoryName: String,
        calendarId: String
    ) async -> Bool {
        guard let accessToken = accessToken else { return false }
        
        let endDate = Calendar.current.date(byAdding: .minute, value: durationMinutes, to: startDate)!
        
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        
        let event: [String: Any] = [
            "summary": title,
            "description": description,
            "start": ["dateTime": formatter.string(from: startDate)],
            "end": ["dateTime": formatter.string(from: endDate)],
            "colorId": colorIdForCategoryName(categoryName)
        ]
        
        let url = URL(string: "https://www.googleapis.com/calendar/v3/calendars/\(calendarId)/events")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: event)
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            return statusCode >= 200 && statusCode < 300
        } catch {
            return false
        }
    }
    
    func findOrCreateCalendar() async -> String? {
        guard let accessToken = accessToken else { return nil }
        
        let listURL = URL(string: "https://www.googleapis.com/calendar/v3/users/me/calendarList")!
        var listRequest = URLRequest(url: listURL)
        listRequest.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, _) = try await URLSession.shared.data(for: listRequest)
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let items = json["items"] as? [[String: Any]] {
                for item in items {
                    if let summary = item["summary"] as? String, summary == calendarName,
                       let id = item["id"] as? String {
                        return id
                    }
                }
            }
        } catch {
            return nil
        }
        
        let createURL = URL(string: "https://www.googleapis.com/calendar/v3/calendars")!
        var createRequest = URLRequest(url: createURL)
        createRequest.httpMethod = "POST"
        createRequest.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        createRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        createRequest.httpBody = try? JSONSerialization.data(withJSONObject: ["summary": calendarName])
        
        do {
            let (data, _) = try await URLSession.shared.data(for: createRequest)
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let id = json["id"] as? String {
                return id
            }
        } catch {}
        
        return nil
    }
    
    private func colorIdForCategoryName(_ name: String) -> String {
        let lowercased = name.lowercased()
        if lowercased.contains("work") { return "1" }
        if lowercased.contains("project") { return "3" }
        if lowercased.contains("development") || lowercased.contains("learn") { return "2" }
        if lowercased.contains("fitness") || lowercased.contains("health") { return "6" }
        if lowercased.contains("friend") || lowercased.contains("family") { return "5" }
        return "4"
    }
}
