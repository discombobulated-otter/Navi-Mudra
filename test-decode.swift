import Foundation

enum LoanType: String, Codable {
    case personal, home, vehicle, business, education, gold, insurance, taxation, quick, government
}

struct LoanProductDocument: Codable {
    let id: UUID
    let loanProductId: UUID
    let documentType: String
    let isMandatory: Bool
    let createdAt: Date
}

struct LoanFormField: Codable {
    let id: UUID
    let pageId: UUID
    let label: String
    let fieldKey: String
    let fieldType: String
    let isRequired: Bool
    let placeholder: String?
    let optionsJson: String?
    let defaultValue: String?
    let helpText: String?
    let fieldOrder: Int
    let createdAt: Date
}

struct LoanFormPage: Codable {
    let id: UUID
    let templateId: UUID
    let title: String
    let description: String?
    let pageNumber: Int
    var fields: [LoanFormField] = []
    let createdAt: Date
}

struct LoanFormTemplate: Codable {
    let id: UUID
    let loanProductId: UUID
    let title: String
    let loanType: LoanType
    var pages: [LoanFormPage] = []
    let createdAt: Date
    let updatedAt: Date
}

struct LoanProduct: Codable {
    let id: UUID
    var name: String
    let loanType: LoanType
    var description: String

    var minimumAmount: Double
    var maximumAmount: Double
    var minimumTenure: Int
    var maximumTenure: Int
    var interestRate: Double
    var processingFee: Double
    var penaltyRate: Double

    var minimumSalary: Double
    var minimumCreditScore: Int
    var maxDtiRatio: Double

    var featuresJson: String?
    var isActive: Bool

    let createdAt: Date
    var updatedAt: Date
    var closureDate: Date?
    var isClosed: Bool

    var configuredById: UUID? = nil

    var formTemplate: LoanFormTemplate?
    var requiredDocuments: [LoanProductDocument] = []
}

let jsonString = """
[
  {
    "id": "12546438-1610-4d89-b171-e7b55f88adad",
    "name": "Education Loan",
    "loanType": "education",
    "description": "Invest in education — cover tuition, living expenses and more.",
    "minimumAmount": 100000,
    "maximumAmount": 7500000,
    "minimumTenure": 12,
    "maximumTenure": 120,
    "interestRate": 9.5,
    "processingFee": 1000,
    "penaltyRate": 1.5,
    "minimumSalary": 0,
    "minimumCreditScore": 600,
    "maxDtiRatio": 50,
    "featuresJson": null,
    "isActive": true,
    "closureDate": null,
    "configuredById": null,
    "createdAt": "2026-06-03T05:57:15.282Z",
    "updatedAt": "2026-06-03T05:57:15.282Z",
    "isClosed": false,
    "requiredDocuments": [],
    "formTemplate": null
  }
]
"""

let data = jsonString.data(using: .utf8)!
let decoder = JSONDecoder()

decoder.dateDecodingStrategy = .custom { decoder in
    let container = try decoder.singleValueContainer()
    let dateStr = try container.decode(String.self)
    
    let isoFormatter = ISO8601DateFormatter()
    isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let date = isoFormatter.date(from: dateStr) { return date }
    
    let standardIsoFormatter = ISO8601DateFormatter()
    if let date = standardIsoFormatter.date(from: dateStr) { return date }
    
    throw DecodingError.dataCorruptedError(in: container, debugDescription: "Cannot decode date")
}

do {
    let products = try decoder.decode([LoanProduct].self, from: data)
    print("Success! decoded \(products.count) products")
} catch {
    print("Decoding failed: \(error)")
}
