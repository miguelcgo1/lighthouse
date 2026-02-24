import SwiftUI
import SwiftData

enum TimePeriod: String, CaseIterable {
    case day = "Day"
    case week = "Week"
    case month = "Month"
}

struct AnalyticsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var entries: [Entry]
    
    @State private var selectedPeriod: TimePeriod = .week
    
    private var filteredEntries: [Entry] {
        let calendar = Calendar.current
        let now = Date()
        
        switch selectedPeriod {
        case .day:
            let startOfDay = calendar.startOfDay(for: now)
            return entries.filter { $0.timestamp >= startOfDay }
        case .week:
            let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now))!
            return entries.filter { $0.timestamp >= startOfWeek }
        case .month:
            let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
            return entries.filter { $0.timestamp >= startOfMonth }
        }
    }
    
    private var previousPeriodEntries: [Entry] {
        let calendar = Calendar.current
        let now = Date()
        
        switch selectedPeriod {
        case .day:
            let startOfYesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now))!
            let endOfYesterday = calendar.startOfDay(for: now)
            return entries.filter { $0.timestamp >= startOfYesterday && $0.timestamp < endOfYesterday }
        case .week:
            let startOfThisWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now))!
            let startOfLastWeek = calendar.date(byAdding: .weekOfYear, value: -1, to: startOfThisWeek)!
            return entries.filter { $0.timestamp >= startOfLastWeek && $0.timestamp < startOfThisWeek }
        case .month:
            let startOfThisMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
            let startOfLastMonth = calendar.date(byAdding: .month, value: -1, to: startOfThisMonth)!
            return entries.filter { $0.timestamp >= startOfLastMonth && $0.timestamp < startOfThisMonth }
        }
    }
    
    private var categoryHours: [(name: String, color: String, hours: Int)] {
        var hours: [String: (color: String, count: Int)] = [:]
        for entry in filteredEntries {
            if let existing = hours[entry.categoryName] {
                hours[entry.categoryName] = (existing.color, existing.count + 1)
            } else {
                hours[entry.categoryName] = (entry.categoryColor, 1)
            }
        }
        return hours.map { (name: $0.key, color: $0.value.color, hours: $0.value.count) }
            .sorted { $0.hours > $1.hours }
    }
    
    private var totalHours: Int {
        filteredEntries.count
    }
    
    private var previousTotalHours: Int {
        previousPeriodEntries.count
    }
    
    private var trend: Int {
        totalHours - previousTotalHours
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                // Period selector
                HStack(spacing: 0) {
                    ForEach(TimePeriod.allCases, id: \.self) { period in
                        Button {
                            selectedPeriod = period
                        } label: {
                            Text(period.rawValue)
                                .font(.system(size: 14, weight: selectedPeriod == period ? .medium : .regular))
                                .foregroundStyle(selectedPeriod == period ? .primary : .secondary)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 20)
                
                // Total hours with trend
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.5)
                    
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("\(totalHours)h")
                            .font(.system(size: 48, weight: .light))
                        
                        if trend != 0 {
                            HStack(spacing: 2) {
                                Image(systemName: trend > 0 ? "arrow.up" : "arrow.down")
                                    .font(.system(size: 12))
                                Text("\(abs(trend))h")
                                    .font(.system(size: 14))
                            }
                            .foregroundStyle(trend > 0 ? .green : .red)
                        }
                    }
                }
                
                // Category breakdown
                if !categoryHours.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("By Category")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                            .tracking(0.5)
                        
                        ForEach(categoryHours, id: \.name) { item in
                            AnalyticsCategoryRow(
                                name: item.name,
                                colorName: item.color,
                                hours: item.hours,
                                total: totalHours,
                                previousHours: previousHours(for: item.name)
                            )
                        }
                    }
                } else {
                    VStack(spacing: 8) {
                        Text("No data for this period")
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
    }
    
    private func previousHours(for categoryName: String) -> Int {
        previousPeriodEntries.filter { $0.categoryName == categoryName }.count
    }
}

struct AnalyticsCategoryRow: View {
    let name: String
    let colorName: String
    let hours: Int
    let total: Int
    let previousHours: Int
    
    private var percentage: Double {
        total > 0 ? Double(hours) / Double(total) : 0
    }
    
    private var trend: Int {
        hours - previousHours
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
                
                if trend != 0 {
                    HStack(spacing: 2) {
                        Image(systemName: trend > 0 ? "arrow.up" : "arrow.down")
                            .font(.system(size: 10))
                        Text("\(abs(trend))")
                            .font(.system(size: 12))
                    }
                    .foregroundStyle(trend > 0 ? .green : .red)
                }
                
                Spacer()
                
                Text("\(hours)h")
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundStyle(.secondary)
                
                Text("(\(Int(percentage * 100))%)")
                    .font(.system(size: 12))
                    .foregroundStyle(.tertiary)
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

#Preview {
    AnalyticsView()
        .modelContainer(for: [Entry.self, Settings.self, CustomCategory.self], inMemory: true)
}
