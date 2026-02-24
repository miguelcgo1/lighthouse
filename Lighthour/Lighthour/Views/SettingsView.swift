import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settingsArray: [Settings]
    @ObservedObject var googleService = GoogleCalendarService.shared
    @State private var showingGoogleAuth = false
    
    private var settings: Settings {
        if let existing = settingsArray.first {
            return existing
        }
        let newSettings = Settings()
        modelContext.insert(newSettings)
        return newSettings
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                // Tracking Window
                SettingsSection(title: "Tracking") {
                    SettingsRow(label: "From") {
                        Picker("", selection: Binding(
                            get: { settings.startHour },
                            set: { settings.startHour = $0 }
                        )) {
                            ForEach(0..<24, id: \.self) { hour in
                                Text(formatHour(hour)).tag(hour)
                            }
                        }
                        .labelsHidden()
                        .tint(.primary)
                    }
                    
                    SettingsRow(label: "Until") {
                        Picker("", selection: Binding(
                            get: { settings.endHour },
                            set: { settings.endHour = $0 }
                        )) {
                            ForEach(0..<24, id: \.self) { hour in
                                Text(formatHour(hour)).tag(hour)
                            }
                        }
                        .labelsHidden()
                        .tint(.primary)
                    }
                }
                
                // Notifications
                SettingsSection(title: "Notifications") {
                    SettingsRow(label: "Hourly prompts") {
                        Toggle("", isOn: Binding(
                            get: { settings.isNotificationsEnabled },
                            set: { newValue in
                                settings.isNotificationsEnabled = newValue
                                if newValue {
                                    NotificationService.shared.requestPermission { granted in
                                        if granted {
                                            NotificationService.shared.scheduleHourlyNotifications(
                                                startHour: settings.startHour,
                                                endHour: settings.endHour
                                            )
                                        } else {
                                            settings.isNotificationsEnabled = false
                                        }
                                    }
                                } else {
                                    NotificationService.shared.cancelAllNotifications()
                                }
                            }
                        ))
                        .labelsHidden()
                        .tint(.primary)
                    }
                }
                
                // Calendar
                SettingsSection(title: "Calendar") {
                    // Apple Calendar
                    CalendarOptionRow(
                        title: "Apple Calendar",
                        isConnected: settings.calendarType == .apple,
                        onConnect: {
                            Task {
                                let granted = await AppleCalendarService.shared.requestAccess()
                                if granted {
                                    if let calId = AppleCalendarService.shared.findOrCreateCalendar() {
                                        settings.calendarType = .apple
                                        settings.appleCalendarId = calId
                                        settings.googleCalendarId = nil
                                    }
                                }
                            }
                        },
                        onDisconnect: {
                            settings.calendarType = .none
                            settings.appleCalendarId = nil
                        }
                    )
                    
                    // Google Calendar
                    CalendarOptionRow(
                        title: "Google Calendar",
                        isConnected: settings.calendarType == .google,
                        onConnect: {
                            showingGoogleAuth = true
                        },
                        onDisconnect: {
                            googleService.signOut()
                            settings.calendarType = .none
                            settings.googleCalendarId = nil
                        }
                    )
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
        }
        .background(Color(.systemBackground))
        .sheet(isPresented: $showingGoogleAuth) {
            GoogleAuthView { success in
                showingGoogleAuth = false
                if success {
                    Task {
                        if let calId = await googleService.findOrCreateCalendar() {
                            settings.calendarType = .google
                            settings.googleCalendarId = calId
                            settings.appleCalendarId = nil
                        }
                    }
                }
            }
        }
    }
    
    private func formatHour(_ hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date())!
        return formatter.string(from: date)
    }
}

struct CalendarOptionRow: View {
    let title: String
    let isConnected: Bool
    let onConnect: () -> Void
    let onDisconnect: () -> Void
    
    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 15))
            Spacer()
            if isConnected {
                HStack(spacing: 12) {
                    Text("Connected")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                    Button("Remove") {
                        onDisconnect()
                    }
                    .font(.system(size: 13))
                    .foregroundStyle(.red.opacity(0.8))
                }
            } else {
                Button("Connect") {
                    onConnect()
                }
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct GoogleAuthView: View {
    let onComplete: (Bool) -> Void
    @State private var isLoading = false
    
    var body: some View {
        VStack(spacing: 20) {
            if isLoading {
                ProgressView()
                Text("Connecting...")
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
            } else {
                Text("Connect Google Calendar")
                    .font(.system(size: 17, weight: .medium))
                
                Text("This will open a browser to sign in with Google")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                
                Button {
                    isLoading = true
                    if let url = GoogleCalendarService.shared.getAuthURL() {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Text("Continue with Google")
                        .font(.system(size: 15))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 40)
                
                Button("Cancel") {
                    onComplete(false)
                }
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
            }
        }
        .padding()
        .onOpenURL { url in
            Task {
                let success = await GoogleCalendarService.shared.handleCallback(url: url)
                onComplete(success)
            }
        }
    }
}

struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.5)
            
            content
        }
    }
}

struct SettingsRow<Content: View>: View {
    let label: String
    @ViewBuilder let content: Content
    
    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 15))
            Spacer()
            content
        }
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [Entry.self, Settings.self], inMemory: true)
}
