import Foundation

extension LoanApplication {
    public var calculatedEMI: Double {
        guard tenureMonths > 0 else { return 0 }
        let rate = interestRate ?? 11.5
        let monthlyRate = rate / 100 / 12
        guard monthlyRate > 0 else {
            return requestedAmount / Double(tenureMonths)
        }
        let numerator = requestedAmount * monthlyRate * pow(1 + monthlyRate, Double(tenureMonths))
        let denominator = pow(1 + monthlyRate, Double(tenureMonths)) - 1
        return numerator / denominator
    }
    
    public var totalAmountPayable: Double {
        calculatedEMI * Double(tenureMonths)
    }
}
