import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settingsArray: [Settings]
    @Query(sort: \CustomCategory.sortOrder) private var categories: [CustomCategory]
    @ObservedObject var googleService = GoogleCalendarService.shared
    @State private var showingGoogleAuth = false
    @State private var showingAddCategory = false
    @State private var showingAddQuietBlock = false
    @State private var categoryToEdit: CustomCategory?
    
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
                            set: { 
                                settings.startHour = $0
                                rescheduleNotifications()
                            }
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
                            set: { 
                                settings.endHour = $0
                                rescheduleNotifications()
                            }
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
                    SettingsRow(label: "Enabled") {
                        Toggle("", isOn: Binding(
                            get: { settings.isNotificationsEnabled },
                            set: { newValue in
                                settings.isNotificationsEnabled = newValue
                                if newValue {
                                    NotificationService.shared.requestPermission { granted in
                                        if granted {
                                            rescheduleNotifications()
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
                    
                    SettingsRow(label: "Frequency") {
                        Picker("", selection: Binding(
                            get: { settings.notificationFrequency },
                            set: { 
                                settings.notificationFrequency = $0
                                rescheduleNotifications()
                            }
                        )) {
                            Text("Every hour").tag(1)
                            Text("Every 2 hours").tag(2)
                            Text("Every 3 hours").tag(3)
                            Text("Every 4 hours").tag(4)
                        }
                        .labelsHidden()
                        .tint(.primary)
                    }
                }
                
                // Quiet Hours
                SettingsSection(title: "Quiet Hours") {
                    if settings.quietBlocks.isEmpty {
                        Text("No quiet hours set")
                            .font(.system(size: 14))
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(settings.quietBlocks) { block in
                            HStack {
                                Text("\(formatHour(block.startHour)) - \(formatHour(block.endHour))")
                                    .font(.system(size: 14))
                                Spacer()
                                Button {
                                    settings.quietBlocks.removeAll { $0.id == block.id }
                                    modelContext.delete(block)
                                    rescheduleNotifications()
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 12))
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    
                    Button {
                        showingAddQuietBlock = true
                    } label: {
                        Text("Add quiet block")
                            .font(.system(size: 14))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                
                // Categories
                SettingsSection(title: "Categories") {
                    ForEach(categories) { category in
                        HStack {
                            Circle()
                                .fill(category.color)
                                .frame(width: 8, height: 8)
                            Text(category.name)
                                .font(.system(size: 14))
                            Spacer()
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            categoryToEdit = category
                        }
                        .swipeActions(edge: .trailing) {
                            Button("Delete", role: .destructive) {
                                modelContext.delete(category)
                            }
                        }
                    }
                    
                    Button {
                        showingAddCategory = true
                    } label: {
                        Text("Add category")
                            .font(.system(size: 14))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                
                // Calendar
                SettingsSection(title: "Calendar") {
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
        .sheet(isPresented: $showingAddCategory) {
            EditCategorySheet(category: nil) { newCategory in
                newCategory.sortOrder = categories.count
                modelContext.insert(newCategory)
            }
        }
        .sheet(item: $categoryToEdit) { category in
            EditCategorySheet(category: category)
        }
        .sheet(isPresented: $showingAddQuietBlock) {
            AddQuietBlockSheet { block in
                settings.quietBlocks.append(block)
                rescheduleNotifications()
            }
        }
        .onAppear {
            initializeDefaultCategories()
        }
    }
    
    private func formatHour(_ hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date())!
        return formatter.string(from: date)
    }
    
    private func rescheduleNotifications() {
        guard settings.isNotificationsEnabled else { return }
        NotificationService.shared.scheduleNotifications(
            startHour: settings.startHour,
            endHour: settings.endHour,
            frequency: settings.notificationFrequency,
            quietBlocks: settings.quietBlocks
        )
    }
    
    private func initializeDefaultCategories() {
        if categories.isEmpty {
            for category in CustomCategory.defaultCategories() {
                modelContext.insert(category)
            }
        }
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

struct EditCategorySheet: View {
    @Environment(\.dismiss) private var dismiss
    let category: CustomCategory?
    var onSave: ((CustomCategory) -> Void)?
    
    @State private var name: String = ""
    @State private var selectedColor: String = "blue"
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
                
                Spacer()
                
                Text(category == nil ? "Add Category" : "Edit Category")
                    .font(.system(size: 15, weight: .medium))
                
                Spacer()
                
                Button("Save") {
                    save()
                }
                .font(.system(size: 15, weight: .medium))
                .disabled(name.isEmpty)
            }
            .padding(.top, 20)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Name")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)
                
                TextField("Category name", text: $name)
                    .font(.system(size: 17))
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Color")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)
                
                HStack(spacing: 12) {
                    ForEach(CustomCategory.availableColors, id: \.self) { colorName in
                        Circle()
                            .fill(colorFor(colorName))
                            .frame(width: 28, height: 28)
                            .overlay {
                                if selectedColor == colorName {
                                    Circle()
                                        .stroke(Color.primary, lineWidth: 2)
                                        .frame(width: 34, height: 34)
                                }
                            }
                            .onTapGesture {
                                selectedColor = colorName
                            }
                    }
                }
            }
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .background(Color(.systemBackground))
        .onAppear {
            if let category = category {
                name = category.name
                selectedColor = category.colorName
            }
        }
    }
    
    private func colorFor(_ name: String) -> Color {
        switch name {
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
    
    private func save() {
        if let category = category {
            category.name = name
            category.colorName = selectedColor
        } else {
            let newCategory = CustomCategory(name: name, colorName: selectedColor)
            onSave?(newCategory)
        }
        dismiss()
    }
}

struct AddQuietBlockSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (QuietBlock) -> Void
    
    @State private var startHour: Int = 12
    @State private var endHour: Int = 13
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
                
                Spacer()
                
                Text("Add Quiet Block")
                    .font(.system(size: 15, weight: .medium))
                
                Spacer()
                
                Button("Save") {
                    let block = QuietBlock(startHour: startHour, endHour: endHour)
                    onSave(block)
                    dismiss()
                }
                .font(.system(size: 15, weight: .medium))
            }
            .padding(.top, 20)
            
            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("From")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.5)
                    
                    Picker("", selection: $startHour) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text(formatHour(hour)).tag(hour)
                        }
                    }
                    .labelsHidden()
                    .tint(.primary)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Until")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.5)
                    
                    Picker("", selection: $endHour) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text(formatHour(hour)).tag(hour)
                        }
                    }
                    .labelsHidden()
                    .tint(.primary)
                }
            }
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .background(Color(.systemBackground))
    }
    
    private func formatHour(_ hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date())!
        return formatter.string(from: date)
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [Entry.self, Settings.self, CustomCategory.self, QuietBlock.self], inMemory: true)
}
