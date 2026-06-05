import Foundation
import FoundationModels

class AppleIntelligenceService {
    static let shared = AppleIntelligenceService()
    
    private init() {}
    
    /// Generates a local risk explanation using Apple Foundation Models.
    func generateLocalRiskExplanation(
        creditScore: Int,
        dtiRatio: Double,
        tenureMonths: Int,
        employmentType: String,
        computedRiskScore: Int
    ) async throws -> String {
        // Get the default system model
        let model = SystemLanguageModel.default
        
        // Create a session to start interacting
        let session = LanguageModelSession()
        
        let prompt = """
        You are a senior banking risk analyst AI. The borrower's computed risk score is \(computedRiskScore) out of 100 (where 0 is EXTREMELY SAFE/LOW RISK and 100 is EXTREMELY RISKY/HIGH RISK).
        Based on this score and the following borrower profile, provide a brief 1-2 sentence explanation of the risk factors.

        Borrower Profile:
        - Credit Score: \(creditScore)
        - Debt-to-Income Ratio: \(String(format: "%.2f", dtiRatio))
        - Repayment Tenure: \(tenureMonths) months
        - Employment Type: \(employmentType)
        """
        
        // Send a prompt and await the response
        let response = try await session.respond(to: prompt)
        
        return "Generated locally via Apple Intelligence: " + response.content.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
    }

    /// Generates a local explanation for the suggested interest rate using Apple Foundation Models.
    func generateLocalInterestRateExplanation(
        suggestedRate: Double,
        creditScore: Int,
        dtiRatio: Double,
        tenureMonths: Int,
        employmentType: String,
        computedRiskScore: Int
    ) async throws -> String {
        let model = SystemLanguageModel.default
        let session = LanguageModelSession()
        
        let prompt = """
        You are a senior banking risk analyst AI. The borrower's computed risk score is \(computedRiskScore) out of 100.
        Based on this score and the following borrower profile, we are suggesting an interest rate of \(String(format: "%.1f", suggestedRate))%.
        Provide a brief 1-2 sentence explanation of why this interest rate is appropriate.

        Borrower Profile:
        - Credit Score: \(creditScore)
        - Debt-to-Income Ratio: \(String(format: "%.2f", dtiRatio))
        - Repayment Tenure: \(tenureMonths) months
        - Employment Type: \(employmentType)
        """
        
        let response = try await session.respond(to: prompt)
        return "Generated locally via Apple Intelligence: " + response.content.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
    }
}
