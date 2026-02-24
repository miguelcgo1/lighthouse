import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $selectedTab) {
                WeeklyReportView()
                    .tag(0)
                SettingsView()
                    .tag(1)
                ChatView()
                    .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            
            HStack(spacing: 0) {
                TabButton(title: "This Week", isSelected: selectedTab == 0) {
                    selectedTab = 0
                }
                TabButton(title: "Settings", isSelected: selectedTab == 1) {
                    selectedTab = 1
                }
                TabButton(title: "Ask", isSelected: selectedTab == 2) {
                    selectedTab = 2
                }
            }
            .padding(.horizontal, 20)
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
                .font(.system(size: 14, weight: isSelected ? .medium : .regular))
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
