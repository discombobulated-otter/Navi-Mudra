//
//  ChatScreen.swift
//  lms
//

import SwiftUI

struct ChatScreen: View {
    let applicationId: UUID
    var viewModel: BorrowerViewModel

    @State private var chatViewModel = BorrowerChatAPIViewModel()
    @State private var messageText = ""
    @State private var scrollTrigger = UUID()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Custom Header Bar
            headerBar

            if let error = chatViewModel.errorMessage {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.white)
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.leading)
                    Spacer()
                    Button {
                        chatViewModel.errorMessage = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.white.opacity(0.8))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.red.opacity(0.9))
                .transition(.move(edge: .top))
                .animation(.easeInOut, value: chatViewModel.errorMessage)
            }

            // Messages
            ScrollViewReader { proxy in
                ScrollView {
                    if chatViewModel.isLoading && chatViewModel.messages.isEmpty {
                        ProgressView()
                            .padding(.top, 60)
                    } else if chatViewModel.messages.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "bubble.left")
                                .font(.system(size: 36))
                                .foregroundColor(AppTheme.Colors.textSecondary.opacity(0.4))
                            Text("No messages yet")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.Colors.textSecondary)
                            Text("Send a message to start the conversation.")
                                .font(.caption)
                                .foregroundColor(AppTheme.Colors.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                    } else {
                        LazyVStack(spacing: 2) {
                            ForEach(chatViewModel.messages) { msg in
                                chatBubble(msg)
                                    .id(msg.id)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
                .onChange(of: chatViewModel.messages.count) { _, _ in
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
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .navigationBarHidden(true)
        .navigationBarBackButtonHidden(true)
        .task {
            await chatViewModel.loadMessages(applicationId: applicationId.uuidString.lowercased())
            scrollTrigger = UUID()
        }
        .onDisappear {
            chatViewModel.disconnectWebSocket()
        }
    }

    // MARK: - Header Bar
    private var headerBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                ZStack {
                    Circle()
                        .fill(AppTheme.Colors.surface)
                        .frame(width: 40, height: 40)
                        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
                    Image(systemName: "chevron.left")
                        .font(.body.bold())
                        .foregroundColor(.black)
                }
            }

            Spacer()

            Text(chatViewModel.applicationInfo?.borrowerName ?? "Loan Officer")
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(AppTheme.Colors.textPrimary)

            Spacer()

            // To balance the layout and keep the name centered
            Circle()
                .frame(width: 40, height: 40)
                .opacity(0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(AppTheme.Colors.background)
    }

    // MARK: - Helpers

    func sendMessage() {
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        
        messageText = ""
        
        Task {
            let _ = await chatViewModel.sendMessage(applicationId: applicationId.uuidString.lowercased(), text: text)
            scrollTrigger = UUID()
        }
    }

    func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.2)) {
            if let last = chatViewModel.messages.last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }

    @ViewBuilder
    func chatBubble(_ msg: BorrowerChatMessage) -> some View {
        let isBorrower = msg.senderRole == "borrower"

        HStack {
            if isBorrower { Spacer(minLength: 60) }

            VStack(alignment: isBorrower ? .trailing : .leading, spacing: 3) {
                Text(msg.message)
                    .font(.body)
                    .foregroundColor(isBorrower ? .white : AppTheme.Colors.textPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(isBorrower ? AppTheme.Colors.primary : AppTheme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                if let date = msg.createdAt {
                    Text(formatTime(date))
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .padding(isBorrower ? .trailing : .leading, 4)
                }
            }

            if !isBorrower { Spacer(minLength: 60) }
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

// MARK: - Preview
#Preview {
    NavigationStack {
        ChatScreen(
            applicationId: BorrowerViewModel.previewActiveLoanUser.session.activeLoans.first?.applicationId ?? UUID(),
            viewModel: .previewActiveLoanUser
        )
    }
}
