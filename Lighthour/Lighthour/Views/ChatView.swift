import SwiftUI
import SwiftData

struct ChatMessage: Identifiable {
    let id = UUID()
    let role: Role
    let content: String
    
    enum Role {
        case user
        case assistant
    }
}

struct ChatView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var entries: [Entry]
    
    @State private var messages: [ChatMessage] = []
    @State private var inputText: String = ""
    @State private var isLoading: Bool = false
    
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
                suggestionButton("Break down Tuesday")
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
            let response = await LLMService.shared.chat(query: query, entries: Array(entries))
            await MainActor.run {
                let assistantMessage = ChatMessage(role: .assistant, content: response)
                messages.append(assistantMessage)
                isLoading = false
            }
        }
    }
}

struct MessageRow: View {
    let message: ChatMessage
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(message.role == .user ? "You" : "Lighthour")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.5)
            
            Text(message.content)
                .font(.system(size: 15))
        }
    }
}

#Preview {
    ChatView()
        .modelContainer(for: [Entry.self, Settings.self], inMemory: true)
}
