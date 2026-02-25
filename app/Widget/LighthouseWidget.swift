import WidgetKit
import SwiftUI

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> DayEntry {
        DayEntry(date: Date(), data: .empty)
    }

    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> ()) {
        let data = WidgetDataManager.shared.load()
        let entry = DayEntry(date: Date(), data: data)
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> ()) {
        let data = WidgetDataManager.shared.load()
        let entry = DayEntry(date: Date(), data: data)
        
        // Refresh every 15 minutes
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
}

struct DayEntry: TimelineEntry {
    let date: Date
    let data: WidgetData
}

struct LighthouseWidgetEntryView: View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .systemSmall:
            SmallWidgetView(data: entry.data)
        default:
            MediumWidgetView(data: entry.data)
        }
    }
}

// MARK: - Small Widget

struct SmallWidgetView: View {
    let data: WidgetData
    
    private var topCategory: WidgetEntryData? {
        data.entries.max(by: { $0.minutes < $1.minutes })
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Today")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
            
            Text(data.formattedTotal)
                .font(.system(size: 36, weight: .light))
            
            Spacer()
            
            if let top = topCategory {
                HStack(spacing: 6) {
                    Circle()
                        .fill(colorFor(top.categoryColor))
                        .frame(width: 8, height: 8)
                    Text(top.categoryName)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .containerBackground(.background, for: .widget)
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
}

// MARK: - Medium/Large Widget

struct MediumWidgetView: View {
    let data: WidgetData
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Today")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text(data.formattedTotal)
                        .font(.system(size: 32, weight: .light))
                }
                Spacer()
            }
            
            if data.entries.isEmpty {
                Text("No entries yet")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 8) {
                    ForEach(data.entries.prefix(4), id: \.categoryName) { entry in
                        CategoryRow(entry: entry, totalMinutes: data.totalMinutes)
                    }
                }
            }
            
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .containerBackground(.background, for: .widget)
    }
}

struct CategoryRow: View {
    let entry: WidgetEntryData
    let totalMinutes: Int
    
    private var percentage: Double {
        totalMinutes > 0 ? Double(entry.minutes) / Double(totalMinutes) : 0
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(entry.categoryName)
                    .font(.system(size: 12))
                Spacer()
                Text(entry.formattedTime)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            
            GeometryReader { geo in
                Rectangle()
                    .fill(Color(.systemGray5))
                    .frame(height: 3)
                    .overlay(alignment: .leading) {
                        Rectangle()
                            .fill(colorFor(entry.categoryColor).opacity(0.8))
                            .frame(width: geo.size.width * percentage, height: 3)
                    }
            }
            .frame(height: 3)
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
}

struct LighthouseWidget: Widget {
    let kind: String = "LighthouseWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            LighthouseWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Lighthouse")
        .description("See your tracked time for today.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

#Preview(as: .systemSmall) {
    LighthouseWidget()
} timeline: {
    DayEntry(date: .now, data: WidgetData(
        totalMinutes: 360,
        entries: [
            WidgetEntryData(categoryName: "Work", categoryColor: "blue", minutes: 240),
            WidgetEntryData(categoryName: "Exercise", categoryColor: "green", minutes: 120)
        ],
        lastUpdated: Date()
    ))
}

#Preview(as: .systemMedium) {
    LighthouseWidget()
} timeline: {
    DayEntry(date: .now, data: WidgetData(
        totalMinutes: 360,
        entries: [
            WidgetEntryData(categoryName: "Work", categoryColor: "blue", minutes: 240),
            WidgetEntryData(categoryName: "Exercise", categoryColor: "green", minutes: 120)
        ],
        lastUpdated: Date()
    ))
}
