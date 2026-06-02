//
//  ChatSupportScreen.swift
//  lms-admin
//
//  Created by Nancy on 27/05/26.
//

import SwiftUI

struct ChatSupportScreen: View {

    @Environment(\.dismiss) var dismiss
    @State private var queries: [LOBorrowerQuery] = []
    @State private var selectedQuery: LOBorrowerQuery? = nil

    var body: some View {

        NavigationStack {

            VStack(spacing: 0) {

                if let query = selectedQuery {
                    chatThreadView(query: query)
                } else {
                    queryListView
                }
            }
            .background(Color.lavenderMist)
            .navigationTitle(selectedQuery != nil ? selectedQuery!.borrowerName : "Chats")
            .navigationBarTitleDisplayMode(selectedQuery != nil ? .inline : .large)
            .toolbar {
                if selectedQuery != nil {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            selectedQuery = nil
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.backward")
                                    .font(.system(size: 17, weight: .semibold))
                                Text("Chats")
                                    .font(.system(size: 17))
                            }
                        }
                    }
                }
            }
//            .withTopBarActions(enabled: selectedQuery == nil)
            .onAppear {
                loadQueries()
            }
        }
    }

    func loadQueries() {
        // Normally this would fetch from an API or data store
        var allQueries: [LOBorrowerQuery] = []
        for app in [LOLoanApplication]() {
            allQueries.append(contentsOf: app.queries)
        }
        queries = allQueries
    }
}

// MARK: - QUERY LIST

extension ChatSupportScreen {

    var queryListView: some View {

        ScrollView {

            VStack(spacing: 12) {

                if queries.isEmpty {
                    EmptyStateView(
                        icon: "bubble.left.and.bubble.right",
                        title: "No Queries",
                        subtitle: "No borrower queries at the moment."
                    )
                } else {
                    ForEach(queries) { query in
                        Button {
                            selectedQuery = query
                        } label: {
                            queryCard(query: query)
                        }
                    }
                }
            }
            .padding()
        }
    }

    func queryCard(query: LOBorrowerQuery) -> some View {

        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(AppTheme.Colors.primaryLight)
                    .frame(width: 44, height: 44)
                Image(systemName: "person.fill")
                    .foregroundStyle(AppTheme.Colors.primary)
                    .font(.system(size: 18, weight: .semibold))
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(query.borrowerName)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                    
                    Spacer()
                    
                    Text(query.date, style: .relative)
                        .font(.system(size: 11))
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                }

                HStack(alignment: .center, spacing: 8) {
                    Text(query.message)
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    StatusBadge(
                        text: query.status.rawValue,
                        color: query.status == .open ? .orange : .green
                    )
                }
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - CHAT THREAD

extension ChatSupportScreen {

    func chatThreadView(query: LOBorrowerQuery) -> some View {

        ChatThreadView(query: query, onSend: { message in
            if let idx = queries.firstIndex(where: { $0.id == query.id }) {
                queries[idx].messages.append(
                    LOChatMessage(text: message, isOfficer: true, timestamp: Date())
                )
                queries[idx].status = .replied
                selectedQuery = queries[idx]
            }
        })
    }
}

// MARK: - CHAT THREAD VIEW

struct ChatThreadView: View {

    let query: LOBorrowerQuery
    let onSend: (String) -> Void
    @State private var messageText = ""

    var body: some View {

        VStack(spacing: 0) {



            // MESSAGES
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(query.messages) { msg in
                        HStack {
                            if msg.isOfficer { Spacer() }

                            VStack(alignment: msg.isOfficer ? .trailing : .leading, spacing: 4) {
                                Text(msg.text)
                                    .padding(12)
                                    .background(msg.isOfficer ? Color.indigoTwilight : Color.white)
                                    .foregroundStyle(msg.isOfficer ? .white : .primary)
                                    .clipShape(RoundedRectangle(cornerRadius: 18))

                                Text(msg.timestamp, style: .time)
                                    .font(.caption2)
                                    .foregroundStyle(.gray)
                            }

                            if !msg.isOfficer { Spacer() }
                        }
                    }
                }
                .padding()
            }


            // INPUT
            HStack(spacing: 12) {

                TextField("Type a reply...", text: $messageText)
                    .padding(12)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                Button {
                    guard !messageText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                    onSend(messageText)
                    messageText = ""
                } label: {
                    Image(systemName: "paperplane.fill")
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Color.indigoTwilight)
                        .clipShape(Circle())
                }
            }
            .padding()
            .background(Color.lavenderMist)
        }
    }
}

#Preview {
    ChatSupportScreen()
}
