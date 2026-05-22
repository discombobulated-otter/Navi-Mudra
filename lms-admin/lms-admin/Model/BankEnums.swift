import Foundation

// MARK: - Enums for Bank Operations

public enum EmployeeRole: String, Codable, CaseIterable {
    case officer
    case manager
    case admin
}

public enum EmployeeStatus: String, Codable {
    case active
    case inactive // Offline
    case banned
}

public enum ReviewStatus: String, Codable {
    case approved
    case rejected
    case sendToManager = "send_to_manager"
    case sendBackToOfficer = "send_back_to_officer"
}

public enum KYCVerificationStatus: String, Codable {
    case pending
    case approved
    case rejected
    case resubmissionRequired
}

public enum RiskLevel: String, Codable {
    case low
    case medium
    case high
    case veryHigh = "very_high"
}

public enum SanctionLetterStatus: String, Codable {
    case generated
    case sent
    case accepted
    case rejected
    case expired
}

public enum PermissionAction: String, Codable {
    case view
    case create
    case edit
    case approve
    case reject
    case delete
}
