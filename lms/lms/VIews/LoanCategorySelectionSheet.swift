//
//  LoanCategorySelectionSheet.swift
//  lms
//
//  Created by Sumit Kumar on 21/05/26.
//

import SwiftUI

struct LoanCategorySelectionSheet: View {
    @Binding var selected: MockData.LoanTypeItem
    let onSelect: (MockData.LoanTypeItem) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Select a loan category below to apply.")
                        .font(.system(size: 13))
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .padding(.horizontal, 4)

                    LazyVGrid(
                        columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                        spacing: 12
                    ) {
                        ForEach(MockData.loanTypes) { item in
                            Button {
                                onSelect(item)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(Color(hex: item.iconBg))
                                            .frame(width: 44, height: 44)
                                        Image(systemName: item.systemImage)
                                            .font(.system(size: 20))
                                            .foregroundColor(Color(hex: item.iconFg))
                                    }
                                    Text(item.name)
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(AppTheme.Colors.textPrimary)
                                    Text(item.subtitle)
                                        .font(.system(size: 11))
                                        .foregroundColor(AppTheme.Colors.textSecondary)
                                    Text(String(format: "%.1f%% p.a.", item.defaultInterestRate))
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundColor(Color(hex: item.iconFg))
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14)
                                .background(AppTheme.Colors.surface)
                                .cornerRadius(AppTheme.Radius.card)
                                .overlay(
                                    RoundedRectangle(cornerRadius: AppTheme.Radius.card)
                                        .stroke(selected.type == item.type
                                                ? AppTheme.Colors.primary : Color.clear, lineWidth: 2)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(16)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("All Loan Categories")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .bold))
                }
            }
        }
    }
}
