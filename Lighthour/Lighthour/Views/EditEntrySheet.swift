import SwiftUI
import SwiftData

struct EditEntrySheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \CustomCategory.sortOrder) private var categories: [CustomCategory]
    @Query private var settingsArray: [Settings]
    
    let entry: Entry?
    let onSave: ((Entry) -> Void)?
    
    @State private var text: String = ""
    @State private var selectedCategoryName: String = "Work"
    @State private var selectedCategoryColor: String = "blue"
    @State private var selectedDate: Date = Date()
    
    private var settings: Settings? {
        settingsArray.first
    }
    
    init(entry: Entry? = nil, onSave: ((Entry) -> Void)? = nil) {
        self.entry = entry
        self.onSave = onSave
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            // Header
            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
                
                Spacer()
                
                Text(entry == nil ? "Add Entry" : "Edit Entry")
                    .font(.system(size: 15, weight: .medium))
                
                Spacer()
                
                Button("Save") {
                    save()
                }
                .font(.system(size: 15, weight: .medium))
            }
            .padding(.top, 20)
            
            // Text input
            VStack(alignment: .leading, spacing: 8) {
                Text("What did you do?")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)
                
                TextField("Describe your activity...", text: $text, axis: .vertical)
                    .font(.system(size: 17))
                    .lineLimit(3...6)
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
            }
            
            // Category picker
            VStack(alignment: .leading, spacing: 8) {
                Text("Category")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(categories) { category in
                            CategoryPill(
                                name: category.name,
                                color: category.color,
                                isSelected: selectedCategoryName == category.name
                            ) {
                                selectedCategoryName = category.name
                                selectedCategoryColor = category.colorName
                            }
                        }
                    }
                }
            }
            
            // Time picker
            VStack(alignment: .leading, spacing: 8) {
                Text("Time")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)
                
                DatePicker("", selection: $selectedDate, displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(maxHeight: 150)
            }
            
            Spacer()
            
            // Save button
            Button {
                save()
            } label: {
                Text("Save")
                    .font(.system(size: 15, weight: .medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
        .background(Color(.systemBackground))
        .onAppear {
            if let entry = entry {
                text = entry.rawText
                selectedCategoryName = entry.categoryName
                selectedCategoryColor = entry.categoryColor
                selectedDate = entry.timestamp
            } else {
                // Default to current hour
                let calendar = Calendar.current
                let hour = calendar.component(.hour, from: Date())
                selectedDate = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
                
                // Default to first category
                if let first = categories.first {
                    selectedCategoryName = first.name
                    selectedCategoryColor = first.colorName
                }
            }
        }
    }
    
    private func save() {
        let savedEntry: Entry
        
        if let entry = entry {
            // Edit existing
            entry.rawText = text
            entry.categoryName = selectedCategoryName
            entry.categoryColor = selectedCategoryColor
            entry.timestamp = selectedDate
            savedEntry = entry
        } else {
            // Create new
            let newEntry = Entry(
                timestamp: selectedDate,
                rawText: text,
                categoryName: selectedCategoryName,
                categoryColor: selectedCategoryColor
            )
            modelContext.insert(newEntry)
            savedEntry = newEntry
        }
        
        // Sync to connected calendars
        syncToCalendars(entry: savedEntry)
        
        onSave?(savedEntry)
        dismiss()
    }
    
    private func syncToCalendars(entry: Entry) {
        guard let settings = settings else { return }
        
        // Sync to Apple Calendar if connected
        if settings.isAppleCalendarConnected, let calendarId = settings.appleCalendarId {
            Task {
                _ = AppleCalendarService.shared.createEvent(
                    title: entry.categoryName,
                    description: entry.rawText,
                    startDate: entry.timestamp,
                    categoryName: entry.categoryName,
                    calendarId: calendarId
                )
            }
        }
        
        // Sync to Google Calendar if connected
        if settings.isGoogleCalendarConnected, let calendarId = settings.googleCalendarId {
            Task {
                _ = await GoogleCalendarService.shared.createEvent(
                    title: entry.categoryName,
                    description: entry.rawText,
                    startDate: entry.timestamp,
                    categoryName: entry.categoryName,
                    calendarId: calendarId
                )
            }
        }
    }
}

struct CategoryPill: View {
    let name: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(name)
                .font(.system(size: 14))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isSelected ? color.opacity(0.2) : Color(.systemGray6))
                .foregroundStyle(isSelected ? color : .primary)
                .cornerRadius(16)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    EditEntrySheet()
        .modelContainer(for: [Entry.self, CustomCategory.self], inMemory: true)
}
