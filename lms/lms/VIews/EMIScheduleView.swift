// EMIScheduleView.swift
// lms

import SwiftUI

// MARK: - Comparable Clamped

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

// MARK: - EMI Schedule View

struct EMIScheduleView: View {
    let calcVM: EMICalculatorViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var expandedMonth: Int? = nil
    @State private var showingYearSummary = false

    private let schedGradient = LinearGradient(
        colors: [Color(hex: "7B5FFF"), Color(hex: "5B37E0")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    private let cPurple  = Color(hex: "6C47FF")
    private let cGreen   = Color(hex: "1D9E75")
    private let cAmber   = Color(hex: "EF9F27")
    private let cRowBg   = Color(hex: "F8F7FF")
    private let cBadgeBg = Color(hex: "EEEDFE")

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                headerStrip
                pickerBar

                if showingYearSummary {
                    annualSummaryTab
                } else {
                    monthlyTab
                }
            }
            .background(Color(hex: "F0EDFF"))
            .navigationTitle("EMI Schedule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(cPurple)
                }
            }
        }
    }

    // MARK: - Header Strip

    private var headerStrip: some View {
        VStack(spacing: 12) {
            // Row 1
            HStack(spacing: 0) {
                headerCell(title: "Monthly EMI", value: calcVM.monthlyEMI.inrFormatted)
                headerDivider
                headerCell(title: "Interest Rate", value: "\(calcVM.effectiveRate.percentFormatted) p.a.")
                headerDivider
                headerCell(title: "Tenure", value: tenureFormatted)
            }

            Rectangle().fill(.white.opacity(0.15)).frame(height: 1)

            // Row 2
            HStack(spacing: 0) {
                headerCell(title: "Principal", value: calcVM.loanAmount.inrCompact)
                headerDivider
                headerCell(title: "Total Interest", value: calcVM.totalInterest.inrCompact)
                headerDivider
                headerCell(title: "Total Payable", value: calcVM.totalPayable.inrCompact)
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 12)
        .background(schedGradient)
    }

    // MARK: - Picker

    private var pickerBar: some View {
        Picker("View", selection: $showingYearSummary) {
            Text("Monthly").tag(false)
            Text("Annual Summary").tag(true)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.white)
    }

    // MARK: - Monthly Tab

    private var monthlyTab: some View {
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
                Section {
                    ForEach(Array(calcVM.schedule.enumerated()), id: \.element.id) { index, row in
                        VStack(spacing: 0) {
                            monthlyRow(row: row)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    withAnimation(.spring(duration: 0.3)) {
                                        expandedMonth = expandedMonth == row.month ? nil : row.month
                                    }
                                }

                            if expandedMonth == row.month {
                                expandedDetail(row: row)
                                    .transition(.opacity.combined(with: .move(edge: .top)))
                            }

                            if index < calcVM.schedule.count - 1 {
                                Divider().padding(.leading, 20)
                            }
                        }
                        .background(Color.white)
                    }
                } header: {
                    monthlyHeader
                }
            }
        }
    }

    private var monthlyHeader: some View {
        HStack(spacing: 0) {
            Text("Month")
                .frame(width: 48, alignment: .leading)
            Text("EMI")
                .frame(width: 72, alignment: .trailing)
            Text("Principal")
                .frame(width: 72, alignment: .trailing)
            Text("Interest")
                .frame(width: 72, alignment: .trailing)
            Spacer()
        }
        .font(.system(size: 11, weight: .medium))
        .foregroundColor(.secondary)
        .padding(.vertical, 10)
        .padding(.horizontal, 16)
        .background(Color.white)
    }

    private func monthlyRow(row: EMIScheduleRow) -> some View {
        HStack(spacing: 0) {
            // Month badge
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(cBadgeBg)
                    .frame(width: 40, height: 40)
                Text("\(row.month)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(cPurple)
            }
            .frame(width: 48, alignment: .leading)

            Text(row.emiAmount.inrRaw)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.primary)
                .frame(width: 72, alignment: .trailing)

            Text(row.principalComponent.inrRaw)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(cGreen)
                .frame(width: 72, alignment: .trailing)

            Text(row.interestComponent.inrRaw)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(cAmber)
                .frame(width: 72, alignment: .trailing)

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func expandedDetail(row: EMIScheduleRow) -> some View {
        let principalFrac = row.emiAmount > 0 ? row.principalComponent / row.emiAmount : 0

        return VStack(alignment: .leading, spacing: 10) {
            // Due date + outstanding
            HStack {
                Label(formatDate(row.dueDate), systemImage: "calendar")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                Spacer()
                Text("Outstanding: \(row.outstandingBalance.inrFormatted)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.primary)
            }

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: "FFF0D6"))
                    RoundedRectangle(cornerRadius: 4)
                        .fill(cGreen)
                        .frame(width: geo.size.width * CGFloat(principalFrac))
                }
            }
            .frame(height: 8)

            // Legend
            HStack(spacing: 16) {
                HStack(spacing: 4) {
                    Circle().fill(cGreen).frame(width: 6, height: 6)
                    Text("Principal: \(row.principalComponent.inrFormatted)")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                HStack(spacing: 4) {
                    Circle().fill(cAmber).frame(width: 6, height: 6)
                    Text("Interest: \(row.interestComponent.inrFormatted)")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(cRowBg)
    }

    // MARK: - Annual Summary Tab

    private var annualSummaryTab: some View {
        let grouped = Dictionary(grouping: calcVM.schedule) { ($0.month - 1) / 12 + 1 }
        let sortedYears = grouped.keys.sorted()

        return ScrollView {
            VStack(spacing: 12) {
                ForEach(sortedYears, id: \.self) { year in
                    if let rows = grouped[year] {
                        yearCard(year: year, rows: rows)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    private func yearCard(year: Int, rows: [EMIScheduleRow]) -> some View {
        let totalPaid = rows.reduce(0) { $0 + $1.emiAmount }
        let totalPrincipal = rows.reduce(0) { $0 + $1.principalComponent }
        let totalInterest = rows.reduce(0) { $0 + $1.interestComponent }
        let endBalance = rows.last?.outstandingBalance ?? 0
        let principalPct = totalPaid > 0 ? totalPrincipal / totalPaid : 0
        let interestPct = totalPaid > 0 ? totalInterest / totalPaid : 0

        return VStack(alignment: .leading, spacing: 14) {
            // Title
            HStack {
                Text("Year \(year)")
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                Text("\(rows.count) EMIs")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }

            // Metrics
            HStack(spacing: 0) {
                yearMetric(label: "Total Paid", value: totalPaid.inrCompact, color: cPurple)
                yearDivider
                yearMetric(label: "Principal", value: totalPrincipal.inrCompact, color: cGreen)
                yearDivider
                yearMetric(label: "Interest", value: totalInterest.inrCompact, color: cAmber)
                yearDivider
                yearMetric(label: "Balance", value: endBalance.inrCompact, color: .primary)
            }

            // Proportion bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 5)
                        .fill(cAmber.opacity(0.3))
                    RoundedRectangle(cornerRadius: 5)
                        .fill(cGreen)
                        .frame(width: geo.size.width * CGFloat(principalPct))
                }
            }
            .frame(height: 10)

            // Legend
            HStack(spacing: 16) {
                HStack(spacing: 4) {
                    Circle().fill(cGreen).frame(width: 6, height: 6)
                    Text(String(format: "Principal %.0f%%", principalPct * 100))
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                HStack(spacing: 4) {
                    Circle().fill(cAmber).frame(width: 6, height: 6)
                    Text(String(format: "Interest %.0f%%", interestPct * 100))
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(14)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
    }

    // MARK: - Helpers

    private func headerCell(title: String, value: String) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.white.opacity(0.65))
                .kerning(0.3)
            Text(value)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private var headerDivider: some View {
        Rectangle().fill(.white.opacity(0.25)).frame(width: 1, height: 36)
    }

    private func yearMetric(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.secondary)
                .kerning(0.3)
            Text(value)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(color)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private var yearDivider: some View {
        Rectangle().fill(Color.gray.opacity(0.15)).frame(width: 1, height: 36)
    }

    private var tenureFormatted: String {
        let y = calcVM.tenureMonths / 12
        let m = calcVM.tenureMonths % 12
        if m == 0 { return "\(y)yr" }
        if y == 0 { return "\(m)mo" }
        return "\(y)yr \(m)mo"
    }

    private func formatDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy"
        return f.string(from: date)
    }
}

// MARK: - Previews

#Preview("EMI Schedule") {
    EMIScheduleView(calcVM: EMICalculatorViewModel())
}
