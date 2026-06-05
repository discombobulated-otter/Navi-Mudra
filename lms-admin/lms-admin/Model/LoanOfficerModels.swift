import SwiftUI

// MARK: - Loan Officer Domain Models
// These are the domain types introduced by the Loan Officer team.
// They power the LoanOfficer views inside Views/LoanOfficer/.

// MARK: - Enums

enum LOLoanType: String, CaseIterable, Identifiable {
    case homeLoan       = "Home Loan"
    case businessLoan   = "Business Loan"
    case personalLoan   = "Personal Loan"
    case carLoan        = "Car Loan"
    case educationLoan  = "Education Loan"

    var id: String { rawValue }
}

enum ApplicationStage: String, CaseIterable, Identifiable {
    case kycPending     = "KYC Pending"
    case riskReview     = "Risk Review"
    case approved       = "Approved"
    case rejected       = "Rejected"
    case missingDocs    = "Missing Docs"
    case reVerification = "Re-Verification"
    case sanctioned     = "Sanctioned"
    case disbursed      = "Disbursed"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .kycPending:     return .orange
        case .riskReview:     return .red
        case .approved:       return .green
        case .rejected:       return .red
        case .missingDocs:    return .purple
        case .reVerification: return .blue
        case .sanctioned:     return .teal
        case .disbursed:      return .mint
        }
    }

    var icon: String {
        switch self {
        case .kycPending:     return "doc.text.viewfinder"
        case .riskReview:     return "exclamationmark.triangle.fill"
        case .approved:       return "checkmark.circle.fill"
        case .rejected:       return "xmark.circle.fill"
        case .missingDocs:    return "doc.badge.plus"
        case .reVerification: return "arrow.clockwise"
        case .sanctioned:     return "doc.text.fill"
        case .disbursed:      return "banknote.fill"
        }
    }
}

enum LODocumentStatus: String {
    case verified  = "Verified"
    case rejected  = "Rejected"
    case pending   = "Pending"
    case missing   = "Missing"
    case resubmit  = "Resubmit"

    var color: Color {
        switch self {
        case .verified:  return .green
        case .rejected:  return .red
        case .pending:   return .orange
        case .missing:   return .gray
        case .resubmit:  return .blue
        }
    }

    var icon: String {
        switch self {
        case .verified:  return "checkmark.circle.fill"
        case .rejected:  return "xmark.circle.fill"
        case .pending:   return "clock.fill"
        case .missing:   return "doc.badge.plus"
        case .resubmit:  return "arrow.clockwise.circle.fill"
        }
    }
}

enum EMIStatus: String {
    case paid     = "Paid"
    case overdue  = "Overdue"
    case upcoming = "Upcoming"

    var color: Color {
        switch self {
        case .paid:     return .green
        case .overdue:  return .red
        case .upcoming: return .gray
        }
    }
}

enum LOQueryStatus: String {
    case open    = "Open"
    case replied = "Replied"
}

// MARK: - Borrower

struct LOBorrower: Identifiable {
    let id       = UUID()
    let name: String
    let phone: String
    let email: String
    let address: String
    let employment: String
    let employer: String
    let monthlyIncome: String
    let yearsEmployed: Int
}

// MARK: - KYC Document

struct LOKYCDocument: Identifiable, Equatable {
    var id   = UUID()
    let name: String
    let type: String
    var status: LODocumentStatus
    var remarks: String
    var networkId: String? = nil
    var url: String? = nil
}

// MARK: - Risk Profile

struct LORiskProfile {
    let creditScore: Int
    let incomeStability: String
    let repaymentHistory: String
    let debtToIncomeRatio: Double
    let existingLoans: Int
    let riskScore: Int
    let maxEligibleAmount: String
    let recommendedTenure: String
    var aiRiskExplanation: String? = nil

    var riskLevel: LORiskLevel {
        if riskScore <= 35 { return .low }
        else if riskScore <= 65 { return .medium }
        else { return .high }
    }
}

enum LORiskLevel: String {
    case low    = "Low"
    case medium = "Medium"
    case high   = "High"

    var color: Color {
        switch self {
        case .low:    return .green
        case .medium: return .orange
        case .high:   return .red
        }
    }
}

// MARK: - EMI Record

struct LOEMIRecord: Identifiable {
    let id          = UUID()
    let month: String
    let amount: String
    let amountValue: Double
    let dueDate: String
    let paidDate: String?
    let status: EMIStatus
}

// MARK: - Chat / Queries

struct LOChatMessage: Identifiable {
    let id        = UUID()
    let text: String
    let isOfficer: Bool
    let timestamp: Date
}

struct LOBorrowerQuery: Identifiable {
    let id           = UUID()
    let borrowerName: String
    let subject: String
    let message: String
    let date: Date
    var status: LOQueryStatus
    var messages: [LOChatMessage]
}

// MARK: - Loan Application

struct LOLoanApplication: Identifiable {
    let id: String
    let borrower: LOBorrower
    let loanType: LOLoanType
    let amount: String
    let amountValue: Double
    var stage: ApplicationStage
    let backendStatus: String
    let risk: LORiskLevel
    let submissionDate: Date
    let tenure: String
    let interestRate: String
    var documents: [LOKYCDocument]
    let riskProfile: LORiskProfile
    let emiRecords: [LOEMIRecord]
    var queries: [LOBorrowerQuery]
    var officerRemarks: String
    var recommendedRate: String?
    var status: String = "under_review"
}

// MARK: - Sample Data Factory

func loMakeSampleDocuments(scenario: Int) -> [LOKYCDocument] {
    switch scenario {
    case 0:
        return [
            LOKYCDocument(name: "Photograph",    type: "Biometric",  status: .verified, remarks: ""),
            LOKYCDocument(name: "Signature",    type: "Biometric",  status: .pending, remarks: ""),
            LOKYCDocument(name: "Aadhar Card",    type: "Identity",  status: .verified, remarks: ""),
            LOKYCDocument(name: "PAN Card",        type: "Identity",  status: .verified, remarks: ""),
            LOKYCDocument(name: "Salary Slip",     type: "Income",    status: .pending,  remarks: ""),
            LOKYCDocument(name: "Bank Statement",  type: "Financial", status: .verified, remarks: ""),
        ]
    case 1:
        return [
            LOKYCDocument(name: "Photograph",    type: "Biometric",  status: .verified, remarks: ""),
            LOKYCDocument(name: "Signature",    type: "Biometric",  status: .rejected, remarks: "Signature not clear"),
            LOKYCDocument(name: "Aadhar Card",     type: "Identity",  status: .verified, remarks: ""),
            LOKYCDocument(name: "PAN Card",        type: "Identity",  status: .rejected, remarks: "Blurry image"),
            LOKYCDocument(name: "GST Certificate", type: "Business",  status: .verified, remarks: ""),
            LOKYCDocument(name: "Business License",type: "Business",  status: .pending,  remarks: ""),
            LOKYCDocument(name: "Bank Statement",  type: "Financial", status: .verified, remarks: ""),
        ]
    case 2:
        return [
            LOKYCDocument(name: "Photograph",    type: "Biometric",  status: .verified, remarks: ""),
            LOKYCDocument(name: "Signature",    type: "Biometric",  status: .verified, remarks: ""),
            LOKYCDocument(name: "Aadhar Card",    type: "Identity",  status: .verified, remarks: ""),
            LOKYCDocument(name: "PAN Card",        type: "Identity",  status: .verified, remarks: ""),
            LOKYCDocument(name: "Salary Slip",     type: "Income",    status: .verified, remarks: ""),
            LOKYCDocument(name: "Bank Statement",  type: "Financial", status: .verified, remarks: ""),
        ]
    case 3:
        return [
            LOKYCDocument(name: "Photograph",    type: "Biometric",  status: .verified, remarks: ""),
            LOKYCDocument(name: "Signature",    type: "Biometric",  status: .missing, remarks: ""),
            LOKYCDocument(name: "Aadhar Card",     type: "Identity",     status: .verified, remarks: ""),
            LOKYCDocument(name: "PAN Card",        type: "Identity",     status: .verified, remarks: ""),
            LOKYCDocument(name: "Medical License", type: "Professional", status: .verified, remarks: ""),
            LOKYCDocument(name: "Salary Slip",     type: "Income",       status: .missing,  remarks: ""),
            LOKYCDocument(name: "Bank Statement",  type: "Financial",    status: .pending,  remarks: ""),
        ]
    case 4:
        return [
            LOKYCDocument(name: "Photograph",    type: "Biometric",  status: .verified, remarks: ""),
            LOKYCDocument(name: "Signature",    type: "Biometric",  status: .verified, remarks: ""),
            LOKYCDocument(name: "Aadhar Card",    type: "Identity",     status: .verified, remarks: ""),
            LOKYCDocument(name: "PAN Card",        type: "Identity",     status: .pending,  remarks: ""),
            LOKYCDocument(name: "CA Certificate", type: "Professional", status: .verified, remarks: ""),
            LOKYCDocument(name: "Salary Slip",    type: "Income",       status: .verified, remarks: ""),
            LOKYCDocument(name: "ITR Filing",     type: "Financial",    status: .missing,  remarks: ""),
        ]
    default:
        return [
            LOKYCDocument(name: "Photograph",    type: "Biometric",  status: .verified, remarks: ""),
            LOKYCDocument(name: "Signature",    type: "Biometric",  status: .verified, remarks: ""),
            LOKYCDocument(name: "Aadhar Card",   type: "Identity",  status: .verified, remarks: ""),
            LOKYCDocument(name: "PAN Card",       type: "Identity",  status: .verified, remarks: ""),
            LOKYCDocument(name: "Salary Slip",    type: "Income",    status: .verified, remarks: ""),
            LOKYCDocument(name: "Bank Statement", type: "Financial", status: .verified, remarks: ""),
        ]
    }
}

func loMakeSampleEMI(count: Int, overdueIndices: Set<Int>) -> [LOEMIRecord] {
    let months = ["Jan 2025", "Feb 2025", "Mar 2025", "Apr 2025", "May 2025", "Jun 2025"]
    var records: [LOEMIRecord] = []
    for i in 0..<min(count, months.count) {
        let isOverdue = overdueIndices.contains(i)
        let isPaid    = !isOverdue && i < count - 1
        records.append(LOEMIRecord(
            month:       months[i],
            amount:      "₹24,000",
            amountValue: 24000,
            dueDate:     "\(5 + i * 2)/\(months[i])",
            paidDate:    isPaid ? "\(3 + i * 2)/\(months[i])" : nil,
            status:      isOverdue ? .overdue : (isPaid ? .paid : .upcoming)
        ))
    }
    return records
}

func loMakeSampleQueries(borrowerName: String) -> [LOBorrowerQuery] {
    let now = Date()
    return [
        LOBorrowerQuery(
            borrowerName: borrowerName,
            subject: "Loan Status Update",
            message: "When will my loan be approved?",
            date: now.addingTimeInterval(-172800),
            status: .replied,
            messages: [
                LOChatMessage(text: "When will my loan be approved?", isOfficer: false, timestamp: now.addingTimeInterval(-172800)),
                LOChatMessage(text: "Your application is under review. Expected timeline is 3-5 business days.", isOfficer: true, timestamp: now.addingTimeInterval(-86400)),
            ]
        ),
    ]
}

let loSampleBorrowers: [LOBorrower] = [
    LOBorrower(name: "Rahul Sharma",  phone: "+91 98765 43210", email: "rahul.sharma@email.com",
               address: "42, MG Road, Bengaluru 560001",
               employment: "Software Engineer", employer: "Infosys Ltd",
               monthlyIncome: "₹1,20,000", yearsEmployed: 5),
    LOBorrower(name: "Ananya Singh",  phone: "+91 87654 32109", email: "ananya.singh@email.com",
               address: "15, Connaught Place, New Delhi 110001",
               employment: "Business Owner", employer: "Singh Textiles Pvt Ltd",
               monthlyIncome: "₹2,50,000", yearsEmployed: 8),
    LOBorrower(name: "Rohit Verma",   phone: "+91 76543 21098", email: "rohit.verma@email.com",
               address: "78, Marine Drive, Mumbai 400002",
               employment: "Marketing Manager", employer: "Tata Consultancy",
               monthlyIncome: "₹85,000", yearsEmployed: 3),
    LOBorrower(name: "Priya Mehta",   phone: "+91 65432 10987", email: "priya.mehta@email.com",
               address: "23, Park Street, Kolkata 700016",
               employment: "Doctor", employer: "Apollo Hospitals",
               monthlyIncome: "₹1,80,000", yearsEmployed: 6),
    LOBorrower(name: "Karan Patel",   phone: "+91 54321 09876", email: "karan.patel@email.com",
               address: "56, SG Highway, Ahmedabad 380054",
               employment: "CA", employer: "Deloitte India",
               monthlyIncome: "₹1,50,000", yearsEmployed: 4),
    LOBorrower(name: "Meera Nair",    phone: "+91 43210 98765", email: "meera.nair@email.com",
               address: "9, MG Road, Kochi 682011",
               employment: "Professor", employer: "IIT Madras",
               monthlyIncome: "₹95,000", yearsEmployed: 10),
]

let loSampleApplications: [LOLoanApplication] = [
    LOLoanApplication(
        id: "LN-2025-0042",
        borrower: loSampleBorrowers[0],
        loanType: .homeLoan,
        amount: "₹15,00,000", amountValue: 1_500_000,
        stage: .kycPending, backendStatus: "KYC_SUBMITTED", risk: .medium,
        submissionDate: Calendar.current.date(byAdding: .day, value: -5, to: Date())!,
        tenure: "20 Years", interestRate: "8.5%",
        documents: loMakeSampleDocuments(scenario: 0),
        riskProfile: LORiskProfile(creditScore: 742, incomeStability: "Stable",
                                   repaymentHistory: "Good", debtToIncomeRatio: 0.32,
                                   existingLoans: 1, riskScore: 42,
                                   maxEligibleAmount: "₹20,00,000", recommendedTenure: "20 Years"),
        emiRecords: loMakeSampleEMI(count: 6, overdueIndices: [4]),
        queries: loMakeSampleQueries(borrowerName: "Rahul Sharma"),
        officerRemarks: ""
    ),
    LOLoanApplication(
        id: "LN-2025-0038",
        borrower: loSampleBorrowers[1],
        loanType: .businessLoan,
        amount: "₹8,50,000", amountValue: 850_000,
        stage: .riskReview, backendStatus: "UNDER_REVIEW", risk: .high,
        submissionDate: Calendar.current.date(byAdding: .day, value: -8, to: Date())!,
        tenure: "5 Years", interestRate: "12.0%",
        documents: loMakeSampleDocuments(scenario: 1),
        riskProfile: LORiskProfile(creditScore: 618, incomeStability: "Variable",
                                   repaymentHistory: "Fair", debtToIncomeRatio: 0.55,
                                   existingLoans: 3, riskScore: 72,
                                   maxEligibleAmount: "₹10,00,000", recommendedTenure: "5 Years"),
        emiRecords: loMakeSampleEMI(count: 4, overdueIndices: [2, 3]),
        queries: loMakeSampleQueries(borrowerName: "Ananya Singh"),
        officerRemarks: ""
    ),
    LOLoanApplication(
        id: "LN-2025-0035",
        borrower: loSampleBorrowers[2],
        loanType: .personalLoan,
        amount: "₹4,20,000", amountValue: 420_000,
        stage: .approved, backendStatus: "APPROVED", risk: .low,
        submissionDate: Calendar.current.date(byAdding: .day, value: -15, to: Date())!,
        tenure: "3 Years", interestRate: "10.5%",
        documents: loMakeSampleDocuments(scenario: 2),
        riskProfile: LORiskProfile(creditScore: 790, incomeStability: "Stable",
                                   repaymentHistory: "Excellent", debtToIncomeRatio: 0.22,
                                   existingLoans: 0, riskScore: 25,
                                   maxEligibleAmount: "₹8,00,000", recommendedTenure: "3 Years"),
        emiRecords: loMakeSampleEMI(count: 5, overdueIndices: []),
        queries: loMakeSampleQueries(borrowerName: "Rohit Verma"),
        officerRemarks: "All documents verified. Low risk profile."
    ),
    LOLoanApplication(
        id: "LN-2025-0051",
        borrower: loSampleBorrowers[3],
        loanType: .homeLoan,
        amount: "₹25,00,000", amountValue: 2_500_000,
        stage: .missingDocs, backendStatus: "DOCUMENT_REJECTED", risk: .medium,
        submissionDate: Calendar.current.date(byAdding: .day, value: -3, to: Date())!,
        tenure: "15 Years", interestRate: "8.75%",
        documents: loMakeSampleDocuments(scenario: 3),
        riskProfile: LORiskProfile(creditScore: 710, incomeStability: "Stable",
                                   repaymentHistory: "Good", debtToIncomeRatio: 0.38,
                                   existingLoans: 1, riskScore: 48,
                                   maxEligibleAmount: "₹30,00,000", recommendedTenure: "15 Years"),
        emiRecords: loMakeSampleEMI(count: 3, overdueIndices: []),
        queries: loMakeSampleQueries(borrowerName: "Priya Mehta"),
        officerRemarks: ""
    ),
    LOLoanApplication(
        id: "LN-2025-0047",
        borrower: loSampleBorrowers[4],
        loanType: .carLoan,
        amount: "₹7,80,000", amountValue: 780_000,
        stage: .reVerification, backendStatus: "DOCUMENT_REJECTED", risk: .medium,
        submissionDate: Calendar.current.date(byAdding: .day, value: -10, to: Date())!,
        tenure: "5 Years", interestRate: "9.5%",
        documents: loMakeSampleDocuments(scenario: 4),
        riskProfile: LORiskProfile(creditScore: 695, incomeStability: "Stable",
                                   repaymentHistory: "Good", debtToIncomeRatio: 0.41,
                                   existingLoans: 2, riskScore: 55,
                                   maxEligibleAmount: "₹10,00,000", recommendedTenure: "5 Years"),
        emiRecords: loMakeSampleEMI(count: 6, overdueIndices: [3]),
        queries: loMakeSampleQueries(borrowerName: "Karan Patel"),
        officerRemarks: ""
    ),
    LOLoanApplication(
        id: "LN-2025-0029",
        borrower: loSampleBorrowers[5],
        loanType: .educationLoan,
        amount: "₹12,00,000", amountValue: 1_200_000,
        stage: .approved, backendStatus: "APPROVED", risk: .low,
        submissionDate: Calendar.current.date(byAdding: .day, value: -20, to: Date())!,
        tenure: "7 Years", interestRate: "7.5%",
        documents: loMakeSampleDocuments(scenario: 5),
        riskProfile: LORiskProfile(creditScore: 810, incomeStability: "Very Stable",
                                   repaymentHistory: "Excellent", debtToIncomeRatio: 0.18,
                                   existingLoans: 0, riskScore: 18,
                                   maxEligibleAmount: "₹15,00,000", recommendedTenure: "7 Years"),
        emiRecords: loMakeSampleEMI(count: 7, overdueIndices: []),
        queries: loMakeSampleQueries(borrowerName: "Sneha Reddy"),
        officerRemarks: "Strong academic background."
    ),
]
