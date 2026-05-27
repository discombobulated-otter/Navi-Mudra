//
//  ChatScreen.swift
//  lms
//

import SwiftUI

struct ChatScreen: View {
    let applicationId: UUID
    var viewModel: BorrowerViewModel

    @State private var inputText     = ""
    @State private var scrollTrigger = UUID()
    @State private var isTyping      = false

    private let officerName = "Rahul Sharma"

    private var filteredMessages: [LoanMessage] {
        viewModel.dataStore.messages
            .filter { $0.applicationId == applicationId }
            .sorted { $0.createdAt < $1.createdAt }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(filteredMessages) { message in
                            MessageBubble(
                                message:    message,
                                isFromSelf: message.isSentByBorrower
                            )
                            .id(message.id)
                        }

                        if isTyping {
                            TypingBubble(name: officerName)
                                .id("typing")
                        }
                    }
                    .padding(.vertical, 8)
                }
                .onChange(of: filteredMessages.count) { _, _ in scroll(proxy) }
                .onChange(of: isTyping)               { _, _ in scroll(proxy) }
                .onChange(of: scrollTrigger)          { _, _ in scroll(proxy) }
                .onAppear {
                    seedInitialMessages()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { scroll(proxy) }
                }
            }

            Divider()

            // ── Native-style input bar
            HStack(spacing: 8) {
                TextField("iMessage", text: $inputText, axis: .vertical)
                    .lineLimit(1...5)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color(.systemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Color(.systemGray4), lineWidth: 1)
                    )

                // Send button — only visible when text is present, matches iMessage
                if !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button { sendMessage() } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(AppTheme.Colors.primary)
                    }
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.systemGroupedBackground))
            .animation(.spring(duration: 0.2), value: inputText.isEmpty)
        }
        .navigationTitle(officerName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 1) {
                    Text(officerName)
                        .font(.headline)
                    Text("Loan Officer")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    // MARK: - Helpers
    private func scroll(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.2)) {
            if isTyping {
                proxy.scrollTo("typing", anchor: .bottom)
            } else if let last = filteredMessages.last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }

    private func seedInitialMessages() {
        guard filteredMessages.isEmpty else { return }
        let loanType = viewModel.session.applications.first { $0.id == applicationId }?.loanType.rawValue.capitalized ?? "Loan"

        _ = viewModel.dataStore.sendChatMessage(applicationId: applicationId, senderId: viewModel.session.borrowerId, role: "borrower", content: "When will my loan be approved?")
        _ = viewModel.dataStore.sendChatMessage(applicationId: applicationId, senderId: UUID(), role: "officer", content: "Your application is under review. Expected timeline is 3-5 business days.")
        _ = viewModel.dataStore.sendChatMessage(applicationId: applicationId, senderId: UUID(), role: "officer", content: "Hello! I'm your assigned Loan Officer for your \(loanType) Loan. Feel free to ask anything about your documents or disbursement.")

        scrollTrigger = UUID()
    }

    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        inputText = ""

        _ = viewModel.dataStore.sendChatMessage(applicationId: applicationId, senderId: viewModel.session.borrowerId, role: "borrower", content: text)
        scrollTrigger = UUID()
        simulateReply(to: text)
    }

    private func simulateReply(to text: String) {
        isTyping = true
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            await MainActor.run {
                isTyping = false
                let lower = text.lowercased()
                let reply: String
                if lower.contains("document") || lower.contains("kyc") {
                    reply = "Your KYC documents look fine. No further action needed right now."
                } else if lower.contains("emi") || lower.contains("pay") {
                    reply = "You can view and pay your EMIs from the Loan details page."
                } else if lower.contains("disburse") || lower.contains("money") {
                    reply = "Disbursal happens within 24 hours after the sanction letter is accepted."
                } else if lower.contains("thank") || lower.contains("ok") {
                    reply = "You're welcome! Let me know if you need anything else."
                } else {
                    reply = "Got it. I'll note this in your application file and follow up shortly."
                }
                _ = viewModel.dataStore.sendChatMessage(applicationId: applicationId, senderId: UUID(), role: "officer", content: reply)
                scrollTrigger = UUID()
            }
        }
    }
}

// MARK: - Message Bubble
// Matches native iMessage layout:
//   • Self (borrower) → primary colour, trailing, no label
//   • Other (officer) → system grouped bg, leading, no label
//   • Timestamp shown as section header only when gap > 1 min (simplified: always)
private struct MessageBubble: View {
    let message:    LoanMessage
    let isFromSelf: Bool

    private var timeLabel: String {
        let f = DateFormatter(); f.dateFormat = "h:mm a"
        return f.string(from: message.createdAt)
    }

    var body: some View {
        HStack {
            if isFromSelf { Spacer(minLength: 60) }

            VStack(alignment: isFromSelf ? .trailing : .leading, spacing: 3) {
                Text(message.message)
                    .font(.body)
                    .foregroundColor(isFromSelf ? .white : .primary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(isFromSelf ? AppTheme.Colors.primary : Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                Text(timeLabel)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .padding(isFromSelf ? .trailing : .leading, 4)
            }

            if !isFromSelf { Spacer(minLength: 60) }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 2)
    }
}

// MARK: - Typing Indicator
private struct TypingBubble: View {
    let name: String
    @State private var animating = false

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { i in
                        Circle()
                            .fill(Color.secondary.opacity(0.5))
                            .frame(width: 7, height: 7)
                            .offset(y: animating ? -3 : 0)
                            .animation(
                                .easeInOut(duration: 0.4)
                                .repeatForever()
                                .delay(Double(i) * 0.12),
                                value: animating
                            )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                Text("\(name) is typing…")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .padding(.leading, 4)
            }
            Spacer(minLength: 60)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 2)
        .onAppear { animating = true }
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
