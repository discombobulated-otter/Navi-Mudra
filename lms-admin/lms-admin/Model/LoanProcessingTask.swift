import Foundation

// MARK: - Task/Assignment Model

public struct LoanProcessingTask: Codable, Identifiable {
    public let id: UUID
    public let applicationId: UUID
    public let assignedToId: UUID // Employee ID
    public let assignedById: UUID // Manager/Admin ID
    
    public enum TaskType: String, Codable {
        case kycVerification
        case riskAssessment
        case documentReview
        case fieldVerification
        case creditCheck
    }
    
    public enum TaskPriority: String, Codable {
        case low
        case medium
        case high
        case urgent
    }
    
    public var taskType: TaskType
    public var priority: TaskPriority = .medium
    public var description: String?
    
    public var status: String = "pending" // pending, in_progress, completed, rejected
    public var completedAt: Date?
    
    public var dueDate: Date?
    public var createdAt: Date
    public var updatedAt: Date
    
    public init(
        applicationId: UUID,
        assignedToId: UUID,
        assignedById: UUID,
        taskType: TaskType
    ) {
        self.id = UUID()
        self.applicationId = applicationId
        self.assignedToId = assignedToId
        self.assignedById = assignedById
        self.taskType = taskType
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    public var isOverdue: Bool {
        guard let dueDate = dueDate else { return false }
        return dueDate < Date() && status == "pending"
    }
}
