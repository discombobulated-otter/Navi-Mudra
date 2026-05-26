// EMICalculatorModel.swift
// lms

import Foundation
import SwiftUI

// MARK: - BLR Configuration

struct BLRConfig {
    static let baseRate: Double = 8.50

    static func spread(for loanType: LoanType) -> Double {
        switch loanType {
        case .home:       return  0.25
        case .vehicle:    return  0.50
        case .education:  return  0.40
        case .government: return  0.15
        case .personal:   return  2.50
        case .quick:      return  3.50
        case .business:   return  1.50
        case .gold:       return  0.75
        case .insurance:  return  1.00
        case .taxation:   return  2.00
        }
    }

    static func marginRange(for loanType: LoanType) -> ClosedRange<Double> {
        let s = spread(for: loanType)
        return max(0, s - 0.50)...(s + 1.50)
    }

    static func effectiveRate(base: Double, margin: Double) -> Double {
        max(1.0, base + margin)
    }
}

// MARK: - Interest Type

enum InterestType: String, CaseIterable {
    case flat = "Flat Interest"
    case reducingBalance = "Reducing Balance"
}

// MARK: - EMI Schedule Row

struct EMIScheduleRow: Identifiable {
    let id = UUID()
    let month: Int
    let dueDate: Date
    let emiAmount: Double
    let principalComponent: Double
    let interestComponent: Double
    let outstandingBalance: Double
}

// MARK: - EMI Engine

struct EMIEngine {

    // MARK: Flat Interest

    static func flatEMI(principal: Double, annualRate: Double, months: Int) -> Double {
        guard months > 0 else { return 0 }
        let totalInterest = principal * (annualRate / 100.0) * (Double(months) / 12.0)
        return (principal + totalInterest) / Double(months)
    }

    static func flatSchedule(principal: Double, annualRate: Double, months: Int) -> [EMIScheduleRow] {
        guard months > 0 else { return [] }
        let emi = flatEMI(principal: principal, annualRate: annualRate, months: months)
        let monthlyInterest = principal * (annualRate / 100.0) / 12.0
        let monthlyPrincipal = emi - monthlyInterest
        var outstanding = principal
        var rows: [EMIScheduleRow] = []

        for i in 1...months {
            outstanding = max(0, outstanding - monthlyPrincipal)
            let dueDate = Calendar.current.date(byAdding: .month, value: i, to: Date()) ?? Date()
            rows.append(EMIScheduleRow(
                month: i,
                dueDate: dueDate,
                emiAmount: emi,
                principalComponent: monthlyPrincipal,
                interestComponent: monthlyInterest,
                outstandingBalance: outstanding
            ))
        }
        return rows
    }

    // MARK: Reducing Balance

    static func reducingEMI(principal: Double, annualRate: Double, months: Int) -> Double {
        guard months > 0 else { return 0 }
        let r = annualRate / 100.0 / 12.0
        guard r > 0 else { return principal / Double(months) }
        let n = Double(months)
        return principal * r * pow(1 + r, n) / (pow(1 + r, n) - 1)
    }

    static func reducingSchedule(principal: Double, annualRate: Double, months: Int) -> [EMIScheduleRow] {
        guard months > 0 else { return [] }
        let emi = reducingEMI(principal: principal, annualRate: annualRate, months: months)
        let r = annualRate / 100.0 / 12.0
        var outstanding = principal
        var rows: [EMIScheduleRow] = []

        for i in 1...months {
            let interest = outstanding * r
            let principalPart = emi - interest
            outstanding = max(0, outstanding - principalPart)
            let dueDate = Calendar.current.date(byAdding: .month, value: i, to: Date()) ?? Date()
            rows.append(EMIScheduleRow(
                month: i,
                dueDate: dueDate,
                emiAmount: emi,
                principalComponent: principalPart,
                interestComponent: interest,
                outstandingBalance: outstanding
            ))
        }
        return rows
    }

    // MARK: Dispatchers

    static func emi(principal: Double, annualRate: Double, months: Int, type: InterestType) -> Double {
        switch type {
        case .flat:            return flatEMI(principal: principal, annualRate: annualRate, months: months)
        case .reducingBalance: return reducingEMI(principal: principal, annualRate: annualRate, months: months)
        }
    }

    static func schedule(principal: Double, annualRate: Double, months: Int, type: InterestType) -> [EMIScheduleRow] {
        switch type {
        case .flat:            return flatSchedule(principal: principal, annualRate: annualRate, months: months)
        case .reducingBalance: return reducingSchedule(principal: principal, annualRate: annualRate, months: months)
        }
    }
}

// MARK: - EMI Calculator ViewModel

@Observable
final class EMICalculatorViewModel {

    // Inputs
    var selectedLoanType: LoanType = .home
    var loanAmount: Double = 500_000
    var tenureMonths: Int = 24
    var interestType: InterestType = .reducingBalance
    var customMargin: Double

    init() {
        self.customMargin = BLRConfig.spread(for: .home)
    }

    // MARK: Rate Computations

    var defaultMargin: Double { BLRConfig.spread(for: selectedLoanType) }
    var marginRange: ClosedRange<Double> { BLRConfig.marginRange(for: selectedLoanType) }
    var appliedMargin: Double { customMargin }
    var effectiveRate: Double { BLRConfig.effectiveRate(base: BLRConfig.baseRate, margin: appliedMargin) }

    // MARK: EMI Computations

    var monthlyEMI: Double {
        EMIEngine.emi(principal: loanAmount, annualRate: effectiveRate, months: tenureMonths, type: interestType)
    }

    var totalPayable: Double  { monthlyEMI * Double(tenureMonths) }
    var totalInterest: Double { max(0, totalPayable - loanAmount) }
    var processingFee: Double { loanAmount * 0.005 }

    var schedule: [EMIScheduleRow] {
        EMIEngine.schedule(principal: loanAmount, annualRate: effectiveRate, months: tenureMonths, type: interestType)
    }

    // MARK: Loan-type–specific Options

    var quickTenureOptions: [Int] {
        switch selectedLoanType {
        case .home, .education:                return [60, 120, 180, 240, 300, 360]
        case .vehicle, .business, .government: return [12, 24, 36, 48, 60]
        case .personal, .quick:                return [6, 12, 18, 24, 36]
        case .gold:                            return [6, 12, 18, 24]
        case .insurance, .taxation:            return [6, 12, 18, 24]
        }
    }

    var tenureRange: ClosedRange<Double> {
        switch selectedLoanType {
        case .home:      return 12...360
        case .vehicle:   return 12...84
        case .education: return 12...84
        case .gold:      return 6...24
        default:         return 6...60
        }
    }

    var amountRange: ClosedRange<Double> {
        switch selectedLoanType {
        case .home:      return 500_000...50_000_000
        case .vehicle:   return 100_000...5_000_000
        case .education: return 50_000...2_500_000
        case .personal:  return 10_000...1_500_000
        case .business:  return 100_000...10_000_000
        case .gold:      return 10_000...500_000
        default:         return 10_000...5_000_000
        }
    }

    // MARK: Actions

    func onLoanTypeChanged() {
        customMargin = defaultMargin
        let clampedTenure = Double(tenureMonths).clamped(to: tenureRange)
        tenureMonths = Int(clampedTenure)
        loanAmount = loanAmount.clamped(to: amountRange)
    }
}

// MARK: - Double Extensions

extension Double {
    /// ₹ currency, 0 decimal places, Indian grouping — e.g. "₹12,45,000"
    var inrFormatted: String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencySymbol = "₹"
        f.maximumFractionDigits = 0
        f.locale = Locale(identifier: "en_IN")
        return f.string(from: NSNumber(value: self)) ?? "₹\(Int(self))"
    }

    /// Plain digits with commas, Indian grouping — e.g. "12,45,000"
    var inrRaw: String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        f.locale = Locale(identifier: "en_IN")
        return f.string(from: NSNumber(value: self)) ?? "\(Int(self))"
    }

    /// Compact Indian notation — e.g. "₹1.2Cr" / "₹12.5L" / "₹500K"
    var inrCompact: String {
        let a = abs(self)
        let sign = self < 0 ? "-" : ""
        if a >= 10_000_000 {
            return "\(sign)₹\(String(format: "%.1f", self / 10_000_000))Cr"
        } else if a >= 100_000 {
            return "\(sign)₹\(String(format: "%.1f", self / 100_000))L"
        } else if a >= 1_000 {
            return "\(sign)₹\(String(format: "%.0f", self / 1_000))K"
        }
        return "\(sign)₹\(String(format: "%.0f", self))"
    }

    /// Percentage — e.g. "8.50%"
    var percentFormatted: String {
        String(format: "%.2f%%", self)
    }
}
