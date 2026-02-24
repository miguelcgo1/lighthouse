import SwiftUI
import SwiftData

struct JournalView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var entries: [JournalEntry]
    
    @State private var selectedEntry: JournalEntry?
    @State private var showingNewEntry = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Journal")
                    .font(.system(size: 17, weight: .medium))
                
                Spacer()
                
                Button {
                    showingNewEntry = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16))
                        .foregroundStyle(.primary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            
            if entries.isEmpty {
                emptyState
            } else {
                entriesList
            }
        }
        .background(Color(.systemBackground))
        .sheet(isPresented: $showingNewEntry) {
            JournalEditorView(entry: nil)
        }
        .sheet(item: $selectedEntry) { entry in
            JournalEditorView(entry: entry)
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            
            Text("No journal entries yet")
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
            
            Button {
                showingNewEntry = true
            } label: {
                Text("Start writing")
                    .font(.system(size: 14))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color(.systemGray6))
                    .cornerRadius(4)
            }
            .buttonStyle(.plain)
            
            Spacer()
        }
    }
    
    private var entriesList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(entries) { entry in
                    JournalEntryRow(entry: entry)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedEntry = entry
                        }
                        .swipeActions(edge: .trailing) {
                            Button("Delete", role: .destructive) {
                                deleteEntry(entry)
                            }
                        }
                    
                    Divider()
                        .padding(.leading, 20)
                }
            }
        }
    }
    
    private func deleteEntry(_ entry: JournalEntry) {
        // Delete media files
        let directory = entry.mediaDirectory
        try? FileManager.default.removeItem(at: directory)
        
        // Delete entry
        modelContext.delete(entry)
    }
}

struct JournalEntryRow: View {
    let entry: JournalEntry
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.displayTitle)
                    .font(.system(size: 15))
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    Text(formatDate(entry.createdAt))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    
                    if !entry.mediaAttachments.isEmpty {
                        HStack(spacing: 2) {
                            Image(systemName: "paperclip")
                                .font(.system(size: 10))
                            Text("\(entry.mediaAttachments.count)")
                                .font(.system(size: 11))
                        }
                        .foregroundStyle(.secondary)
                    }
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.system(size: 12))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        let calendar = Calendar.current
        
        if calendar.isDateInToday(date) {
            formatter.dateFormat = "h:mm a"
            return "Today, \(formatter.string(from: date))"
        } else if calendar.isDateInYesterday(date) {
            formatter.dateFormat = "h:mm a"
            return "Yesterday, \(formatter.string(from: date))"
        } else {
            formatter.dateFormat = "MMM d, yyyy"
            return formatter.string(from: date)
        }
    }
}

#Preview {
    JournalView()
        .modelContainer(for: [JournalEntry.self], inMemory: true)
}
