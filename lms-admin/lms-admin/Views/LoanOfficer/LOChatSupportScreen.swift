//
//  ChatSupportScreen.swift
//  lms-admin
//

import SwiftUI

// MARK: - Chat Support Screen
// Displays officer-borrower conversations and message threads.
// Uses LOChatAPIViewModel to fetch data from the backend.

struct ChatSupportScreen: View {
    @State private var chatViewModel = LOChatAPIViewModel()
    @State private var selectedConversation: LOChatConversation? = nil
    @State private var searchText = ""

    var body: some View {
        VStack(spacing: 0) {
            if let conversation = selectedConversation {
                chatThreadView(conversation: conversation)
            } else {
                conversationListView
            }
        }
        .background(AppTheme.Colors.background)
        .navigationTitle(selectedConversation != nil ? borrowerName(for: selectedConversation!) : "Chats")
        .toolbarTitleDisplayMode(selectedConversation != nil ? .inline : .inlineLarge)
        .toolbar {
            if selectedConversation != nil {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        selectedConversation = nil
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.black)
                    }
                }
            }
        }
    }
    
    func borrowerName(for conv: LOChatConversation) -> String {
        if let b = conv.borrower {
            return "\(b.firstName) \(b.lastName)"
        }
        return "Borrower"
    }
}

// MARK: - Conversation List

extension ChatSupportScreen {
    var filteredConversations: [LOChatConversation] {
        if searchText.isEmpty { return chatViewModel.conversations }
        return chatViewModel.conversations.filter { conv in
            let name = borrowerName(for: conv).lowercased()
            let loanId = ("LOAN-" + conv.id.suffix(8)).lowercased()
            let query = searchText.lowercased()
            return name.contains(query) || loanId.contains(query)
        }
    }

    var conversationListView: some View {
        VStack(spacing: 0) {
            // Search bar
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                TextField("Search by name or loan ID…", text: $searchText)
                    .autocorrectionDisabled()
                    .autocapitalization(.none)
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }
                }
            }
            .padding(12)
            .background(AppTheme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.04), radius: 6)
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 4)

            ScrollView {
                VStack(spacing: 12) {
                    if chatViewModel.isLoading && chatViewModel.conversations.isEmpty {
                        VStack(spacing: 16) {
                            ProgressView()
                                .padding(.top, 60)
                            Text("Loading conversations…")
                                .font(AppTheme.Font.subhead)
                                .foregroundColor(AppTheme.Colors.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                    } else if filteredConversations.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "bubble.left.and.bubble.right")
                                .font(.system(size: 48))
                                .foregroundColor(AppTheme.Colors.textSecondary.opacity(0.5))
                            Text(searchText.isEmpty ? "No Conversations" : "No Results")
                                .font(AppTheme.Font.title3)
                                .foregroundColor(AppTheme.Colors.textPrimary)
                            Text(searchText.isEmpty ? "Chats with borrowers will appear here." : "Try a different search term.")
                                .font(AppTheme.Font.body)
                                .foregroundColor(AppTheme.Colors.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                    } else {
                        ForEach(filteredConversations) { conversation in
                            Button {
                                selectedConversation = conversation
                            } label: {
                                conversationCard(conversation: conversation)
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .task {
            await chatViewModel.loadConversations()
        }
    }
    
    func conversationCard(conversation: LOChatConversation) -> some View {
        let name = borrowerName(for: conversation)
        let initials = name.split(separator: " ").prefix(2).compactMap { $0.first.map(String.init) }.joined().uppercased()
        let lastMessage = conversation.messages.first
        let loanTypeLabel = (conversation.loanProduct?.loanType ?? conversation.loanType ?? "loan").capitalized
        
        return HStack(spacing: 12) {
            // Avatar with initials
            ZStack {
                Circle()
                    .fill(AppTheme.Colors.primaryLight)
                    .frame(width: 48, height: 48)
                Text(initials)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(AppTheme.Colors.primary)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(name)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                        Text("LOAN-" + conversation.id.suffix(8).uppercased())
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }
                    Spacer()
                    if let msg = lastMessage, let date = msg.createdAt {
                        Text(relativeTime(date))
                            .font(.system(size: 11))
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }
                }
                HStack(alignment: .center, spacing: 8) {
                    Text(lastMessage?.message ?? "No messages yet")
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    Text(loanTypeLabel)
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(AppTheme.Colors.primaryLight)
                        .foregroundColor(AppTheme.Colors.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
    }
    
    func relativeTime(_ date: Date) -> String {
        let s = Date().timeIntervalSince(date)
        if s < 60     { return "Just now" }
        if s < 3600   { return "\(Int(s / 60))m ago" }
        if s < 86400  { return "\(Int(s / 3600))h ago" }
        let days = Int(s / 86400)
        if days == 1  { return "Yesterday" }
        return "\(days)d ago"
    }
}

// MARK: - Chat Thread

extension ChatSupportScreen {
    func chatThreadView(conversation: LOChatConversation) -> some View {
        LOChatThreadView(
            chatViewModel: chatViewModel,
            applicationId: conversation.id,
            borrowerName: borrowerName(for: conversation)
        )
    }
}

// MARK: - Chat Thread View

struct LOChatThreadView: View {
    var chatViewModel: LOChatAPIViewModel
    let applicationId: String
    let borrowerName: String
    
    @State private var messageText = ""
    @State private var scrollTrigger = UUID()
    
    var body: some View {
        VStack(spacing: 0) {
            // Messages
            ScrollViewReader { proxy in
                ScrollView {
                    if chatViewModel.isLoading && chatViewModel.currentMessages.isEmpty {
                        ProgressView()
                            .padding(.top, 60)
                    } else if chatViewModel.currentMessages.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "bubble.left")
                                .font(.system(size: 36))
                                .foregroundColor(AppTheme.Colors.textSecondary.opacity(0.4))
                            Text("No messages yet")
                                .font(AppTheme.Font.subhead)
                                .foregroundColor(AppTheme.Colors.textSecondary)
                            Text("Send a message to start the conversation.")
                                .font(AppTheme.Font.caption)
                                .foregroundColor(AppTheme.Colors.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                    } else {
                        LazyVStack(spacing: 2) {
                            ForEach(chatViewModel.currentMessages) { msg in
                                chatBubble(msg)
                                    .id(msg.id)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
                .onChange(of: chatViewModel.currentMessages.count) { _, _ in
                    scrollToBottom(proxy)
                }
                .onChange(of: scrollTrigger) { _, _ in
                    scrollToBottom(proxy)
                }
            }
            
            
            
            // Input bar
            HStack(spacing: 12) {
                TextField("Type a reply...", text: $messageText)
                    .padding(12)
                    .background(AppTheme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                    )
                
                Button {
                    sendMessage()
                } label: {
                    Image(systemName: "paperplane.fill")
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(
                            messageText.trimmingCharacters(in: .whitespaces).isEmpty
                                ? Color.gray.opacity(0.4)
                                : AppTheme.Colors.primary
                        )
                        .clipShape(Circle())
                }
                .disabled(messageText.trimmingCharacters(in: .whitespaces).isEmpty || chatViewModel.isSending)
            }
            .padding()
            .background(AppTheme.Colors.background)
        }
        .task {
            await chatViewModel.loadMessages(applicationId: applicationId)
            scrollTrigger = UUID()
        }
        .onDisappear {
            chatViewModel.disconnectWebSocket()
        }
    }
    
    func sendMessage() {
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        messageText = ""
        Task {
            let _ = await chatViewModel.sendMessage(applicationId: applicationId, text: text)
            scrollTrigger = UUID()
        }
    }
    
    func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.2)) {
            if let last = chatViewModel.currentMessages.last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }
    
    @ViewBuilder
    func chatBubble(_ msg: LOChatServerMessage) -> some View {
        let isOfficer = msg.senderRole == "officer"
        
        HStack {
            if isOfficer { Spacer(minLength: 60) }
            
            VStack(alignment: isOfficer ? .trailing : .leading, spacing: 3) {
                Text(msg.message)
                    .font(.body)
                    .foregroundColor(isOfficer ? .white : AppTheme.Colors.textPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(isOfficer ? AppTheme.Colors.primary : AppTheme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                
                if let date = msg.createdAt {
                    Text(formatTime(date))
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .padding(isOfficer ? .trailing : .leading, 4)
                }
            }
            
            if !isOfficer { Spacer(minLength: 60) }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 2)
    }
    
    func formatTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f.string(from: date)
    }
}

#Preview {
    NavigationStack {
        ChatSupportScreen()
    }
}
