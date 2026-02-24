import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $selectedTab) {
                WeeklyReportView()
                    .tag(0)
                AnalyticsView()
                    .tag(1)
                JournalView()
                    .tag(2)
                SettingsView()
                    .tag(3)
                ChatView()
                    .tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            
            HStack(spacing: 0) {
                TabButton(title: "Home", isSelected: selectedTab == 0) {
                    selectedTab = 0
                }
                TabButton(title: "Analytics", isSelected: selectedTab == 1) {
                    selectedTab = 1
                }
                TabButton(title: "Journal", isSelected: selectedTab == 2) {
                    selectedTab = 2
                }
                TabButton(title: "Settings", isSelected: selectedTab == 3) {
                    selectedTab = 3
                }
                TabButton(title: "Ask", isSelected: selectedTab == 4) {
                    selectedTab = 4
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color(.systemBackground))
        }
    }
}

struct TabButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: isSelected ? .medium : .regular))
                .foregroundStyle(isSelected ? .primary : .secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ContentView()
}
