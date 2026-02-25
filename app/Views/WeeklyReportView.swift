import SwiftUI
import SwiftData

private func formattedTotal(_ minutes: Int) -> String {
    if minutes >= 60 {
        let h = minutes / 60
        let m = minutes % 60
        return m > 0 ? "\(h)h \(m)m" : "\(h)h"
    }
    return "\(minutes)m"
}

struct WeeklyReportView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var entries: [Entry]
    @State private var showingAddEntry = false
    @State private var entryToEdit: Entry?
    
    private var weekEntries: [Entry] {
        let calendar = Calendar.current
        let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
        return entries.filter { $0.timestamp >= startOfWeek }
    }
    
    private var totalMinutes: Int {
        weekEntries.reduce(0) { $0 + $1.durationMinutes }
    }
    
    private var categoryBreakdown: [(name: String, color: String, minutes: Int)] {
        var mins: [String: (color: String, minutes: Int)] = [:]
        for entry in weekEntries {
            if let existing = mins[entry.categoryName] {
                mins[entry.categoryName] = (existing.color, existing.minutes + entry.durationMinutes)
            } else {
                mins[entry.categoryName] = (entry.categoryColor, entry.durationMinutes)
            }
        }
        return mins.map { (name: $0.key, color: $0.value.color, minutes: $0.value.minutes) }
            .sorted { $0.minutes > $1.minutes }
    }
    
    private var entriesByDay: [(date: Date, entries: [Entry])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: weekEntries) { entry in
            calendar.startOfDay(for: entry.timestamp)
        }
        return grouped.sorted { $0.key > $1.key }.map { (date: $0.key, entries: $0.value.sorted { $0.timestamp > $1.timestamp }) }
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                // Header with add button
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("This Week")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                            .tracking(0.5)
                        
                        Text(formattedTotal(totalMinutes))
                            .font(.system(size: 48, weight: .light, design: .default))
                    }
                    
                    Spacer()
                    
                    Button {
                        showingAddEntry = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .light))
                            .foregroundStyle(.primary)
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 20)
                
                if !categoryBreakdown.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        ForEach(categoryBreakdown, id: \.name) { item in
                            CategoryBarRow(name: item.name, colorName: item.color, minutes: item.minutes, totalMinutes: totalMinutes)
                        }
                    }
                }
                
                // Entries
                if !entriesByDay.isEmpty {
                    VStack(alignment: .leading, spacing: 24) {
                        ForEach(entriesByDay, id: \.date) { day in
                            DaySectionView(date: day.date, entries: day.entries, onEdit: { entry in
                                entryToEdit = entry
                            }, onDelete: { entry in
                                modelContext.delete(entry)
                                WidgetDataManager.shared.refreshWidget(from: modelContext)
                            })
                        }
                    }
                } else {
                    VStack(spacing: 8) {
                        Text("No entries yet")
                            .font(.system(size: 15))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .background(Color(.systemBackground))
        .sheet(isPresented: $showingAddEntry) {
            EditEntrySheet()
        }
        .sheet(item: $entryToEdit) { entry in
            EditEntrySheet(entry: entry)
        }
    }
}

struct CategoryBarRow: View {
    let name: String
    let colorName: String
    let minutes: Int
    let totalMinutes: Int
    
    private var percentage: Double {
        totalMinutes > 0 ? Double(minutes) / Double(totalMinutes) : 0
    }
    
    private var color: Color {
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
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(name)
                    .font(.system(size: 14))
                Spacer()
                Text(formattedTotal(minutes))
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            
            GeometryReader { geo in
                Rectangle()
                    .fill(Color(.systemGray5))
                    .frame(height: 3)
                    .overlay(alignment: .leading) {
                        Rectangle()
                            .fill(color.opacity(0.8))
                            .frame(width: geo.size.width * percentage, height: 3)
                    }
            }
            .frame(height: 3)
        }
    }
}

struct DaySectionView: View {
    let date: Date
    let entries: [Entry]
    let onEdit: (Entry) -> Void
    let onDelete: (Entry) -> Void
    
    private var dateString: String {
        let formatter = DateFormatter()
        if Calendar.current.isDateInToday(date) {
            return "Today"
        } else if Calendar.current.isDateInYesterday(date) {
            return "Yesterday"
        }
        formatter.dateFormat = "EEEE"
        return formatter.string(from: date)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(dateString)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.5)
            
            VStack(spacing: 0) {
                ForEach(entries, id: \.id) { entry in
                    EntryRowView(entry: entry, onEdit: onEdit, onDelete: onDelete)
                    if entry.id != entries.last?.id {
                        Divider()
                            .padding(.leading, 48)
                    }
                }
            }
        }
    }
}

struct EntryRowView: View {
    let entry: Entry
    let onEdit: (Entry) -> Void
    let onDelete: (Entry) -> Void
    
    @State private var offset: CGFloat = 0
    @State private var showingActions = false
    
    private var timeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: entry.timestamp)
    }
    
    var body: some View {
        ZStack(alignment: .trailing) {
            // Action buttons (revealed on swipe)
            HStack(spacing: 0) {
                Spacer()
                
                Button {
                    onEdit(entry)
                    withAnimation { offset = 0 }
                } label: {
                    Image(systemName: "pencil")
                        .foregroundStyle(.white)
                        .frame(width: 60, height: 50)
                        .background(Color.gray)
                }
                
                Button {
                    onDelete(entry)
                } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(.white)
                        .frame(width: 60, height: 50)
                        .background(Color.red)
                }
            }
            
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(timeString)
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundStyle(.secondary)
                    Text(entry.formattedDuration)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.tertiary)
                }
                .frame(width: 42, alignment: .leading)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.summary ?? entry.rawText)
                        .font(.system(size: 15))
                        .lineLimit(2)
                    
                    Text(entry.categoryName)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
            }
            .padding(.vertical, 8)
            .background(Color(.systemBackground))
            .offset(x: offset)
            .gesture(
                DragGesture()
                    .onChanged { value in
                        if value.translation.width < 0 {
                            offset = max(value.translation.width, -120)
                        } else if offset < 0 {
                            offset = min(0, offset + value.translation.width)
                        }
                    }
                    .onEnded { value in
                        withAnimation(.spring(response: 0.3)) {
                            if value.translation.width < -60 {
                                offset = -120
                            } else {
                                offset = 0
                            }
                        }
                    }
            )
            .onTapGesture {
                if offset < 0 {
                    withAnimation { offset = 0 }
                } else {
                    onEdit(entry)
                }
            }
        }
        .clipped()
    }
}

#Preview {
    WeeklyReportView()
        .modelContainer(for: [Entry.self, Settings.self, CustomCategory.self], inMemory: true)
}
