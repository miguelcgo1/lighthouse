import SwiftUI
import SwiftData

struct ChatMessage: Identifiable {
    let id = UUID()
    let role: Role
    let content: String
    
    enum Role {
        case user
        case assistant
        case system
    }
}

struct ChatView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Entry.timestamp, order: .reverse) private var entries: [Entry]
    @Query(sort: \CustomCategory.sortOrder) private var categories: [CustomCategory]
    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var journalEntries: [JournalEntry]
    @Query private var settingsArray: [Settings]
    
    @State private var messages: [ChatMessage] = []
    @State private var inputText: String = ""
    @State private var isLoading: Bool = false
    
    private var settings: Settings? { settingsArray.first }
    
    var body: some View {
        VStack(spacing: 0) {
            if messages.isEmpty {
                emptyStateView
            } else {
                messagesList
            }
            
            inputBar
        }
        .background(Color(.systemBackground))
    }
    
    private var emptyStateView: some View {
        VStack(alignment: .leading, spacing: 24) {
            Spacer()
            
            Text("Ask about your time")
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
            
            VStack(alignment: .leading, spacing: 8) {
                suggestionButton("What did I do most this week?")
                suggestionButton("Change my last entry to Work")
                suggestionButton("Time with friends vs work?")
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
    }
    
    private func suggestionButton(_ text: String) -> some View {
        Button {
            inputText = text
            sendMessage()
        } label: {
            Text(text)
                .font(.system(size: 14))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.systemGray6))
                .cornerRadius(4)
        }
        .buttonStyle(.plain)
    }
    
    private var messagesList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(messages) { message in
                        MessageRow(message: message)
                            .id(message.id)
                    }
                    
                    if isLoading {
                        HStack(spacing: 4) {
                            Text("...")
                                .font(.system(size: 15))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 20)
            }
            .onChange(of: messages.count) {
                if let lastMessage = messages.last {
                    withAnimation {
                        proxy.scrollTo(lastMessage.id, anchor: .bottom)
                    }
                }
            }
        }
    }
    
    private var inputBar: some View {
        HStack(spacing: 12) {
            TextField("Ask...", text: $inputText)
                .font(.system(size: 15))
                .textFieldStyle(.plain)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color(.systemGray6))
                .cornerRadius(4)
                .onSubmit {
                    sendMessage()
                }
            
            Button {
                sendMessage()
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(inputText.isEmpty ? .secondary : .primary)
                    .frame(width: 32, height: 32)
                    .background(inputText.isEmpty ? Color(.systemGray6) : Color(.systemGray5))
                    .cornerRadius(4)
            }
            .buttonStyle(.plain)
            .disabled(inputText.isEmpty || isLoading)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
    
    private func sendMessage() {
        guard !inputText.isEmpty else { return }
        
        let userMessage = ChatMessage(role: .user, content: inputText)
        messages.append(userMessage)
        let query = inputText
        inputText = ""
        isLoading = true
        
        Task {
            let response = await LLMService.shared.chat(query: query, entries: Array(entries), categories: Array(categories), journalEntries: Array(journalEntries))
            await MainActor.run {
                // Handle tool calls
                if let toolCall = response.toolCall {
                    executeToolCall(toolCall)
                }
                
                let assistantMessage = ChatMessage(role: .assistant, content: response.message)
                messages.append(assistantMessage)
                isLoading = false
            }
        }
    }
    
    private func executeToolCall(_ toolCall: LLMService.ToolCall) {
        switch toolCall.name {
        case "edit":
            if let index = toolCall.parameters["index"] as? Int, index < entries.count {
                let entry = entries[index]
                
                if let newCategory = toolCall.parameters["newCategory"] as? String {
                    entry.categoryName = newCategory
                    if let cat = categories.first(where: { $0.name.lowercased() == newCategory.lowercased() }) {
                        entry.categoryColor = cat.colorName
                    }
                }
                
                if let newText = toolCall.parameters["newText"] as? String, !newText.isEmpty {
                    entry.rawText = newText
                    entry.summary = nil
                }
                
                syncEntryToCalendars(entry)
                WidgetDataManager.shared.refreshWidget(from: modelContext)
                
                let systemMsg = ChatMessage(role: .system, content: "Entry updated successfully.")
                messages.append(systemMsg)
            }
            
        case "delete":
            if let index = toolCall.parameters["index"] as? Int, index < entries.count {
                let entry = entries[index]
                modelContext.delete(entry)
                WidgetDataManager.shared.refreshWidget(from: modelContext)
                
                let systemMsg = ChatMessage(role: .system, content: "Entry deleted.")
                messages.append(systemMsg)
            }
            
        default:
            break
        }
    }
    
    private func syncEntryToCalendars(_ entry: Entry) {
        guard let settings = settings else { return }
        
        if settings.isAppleCalendarConnected, let calendarId = settings.appleCalendarId {
            Task {
                _ = AppleCalendarService.shared.createEvent(
                    title: entry.calendarTitle ?? entry.categoryName,
                    description: entry.rawText,
                    startDate: entry.timestamp,
                    durationMinutes: entry.durationMinutes,
                    categoryName: entry.categoryName,
                    calendarId: calendarId
                )
            }
        }
        
        if settings.isGoogleCalendarConnected, let calendarId = settings.googleCalendarId {
            Task {
                _ = await GoogleCalendarService.shared.createEvent(
                    title: entry.calendarTitle ?? entry.categoryName,
                    description: entry.rawText,
                    startDate: entry.timestamp,
                    durationMinutes: entry.durationMinutes,
                    categoryName: entry.categoryName,
                    calendarId: calendarId
                )
            }
        }
    }
}

struct MessageRow: View {
    let message: ChatMessage
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(labelForRole(message.role))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.5)
            
            if message.role == .assistant {
                // Render markdown for assistant messages
                if let attributedString = try? AttributedString(markdown: message.content, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)) {
                    Text(attributedString)
                        .font(.system(size: 15))
                } else {
                    Text(message.content)
                        .font(.system(size: 15))
                }
            } else {
                Text(message.content)
                    .font(.system(size: 15))
                    .foregroundStyle(message.role == .system ? .secondary : .primary)
            }
        }
    }
    
    private func labelForRole(_ role: ChatMessage.Role) -> String {
        switch role {
        case .user: return "You"
        case .assistant: return "Lighthouse"
        case .system: return "System"
        }
    }
}

#Preview {
    ChatView()
        .modelContainer(for: [Entry.self, Settings.self, CustomCategory.self], inMemory: true)
}
