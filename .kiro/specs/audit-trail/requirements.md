# Requirements Document

## Introduction

The Audit Trail feature adds a comprehensive, tamper-proof event log to the Loan Management System (LMS). Every significant action performed by any actor — borrower, loan officer, manager, or admin — is recorded in PostgreSQL via Prisma and surfaced in the admin dashboard (`AdminAuditLogView`). The log captures who did what, on which entity, when, from where, and (for key mutations) what changed. Logging is fire-and-forget: a failure to write an audit entry must never interrupt the primary operation.

## Glossary

- **Audit_Service**: The backend service responsible for persisting audit log entries to the database.
- **AuditLog**: A single immutable record in the `audit_logs` database table representing one auditable event.
- **Actor**: The authenticated user who performed the action (borrower, officer, manager, or admin).
- **Entity**: The primary database object affected by the action (e.g., a `LoanApplication`, `KYCProfile`, `KYCDocument`, `User`, or `LoanProduct`).
- **Action**: A string constant identifying the specific event (e.g., `KYC_DOCUMENT_UPLOADED`, `LOAN_ESCALATED`).
- **Before_State**: A JSON snapshot of the relevant fields of the Entity immediately before a mutation.
- **After_State**: A JSON snapshot of the relevant fields of the Entity immediately after a mutation.
- **Admin_Audit_API**: The backend REST endpoint that serves paginated, filtered audit log data to the admin app.
- **AdminAuditLogView**: The existing SwiftUI view in `lms-admin` that displays audit logs to the system administrator.
- **IP_Address**: The IPv4 or IPv6 address extracted from the HTTP request that triggered the event.
- **Device_Info**: The `User-Agent` header string from the HTTP request that triggered the event.

---

## Requirements

### Requirement 1: Audit Log Data Model

**User Story:** As a system administrator, I want every auditable event to be stored with a consistent, rich structure, so that I can reconstruct the full history of any entity.

#### Acceptance Criteria

1. THE Audit_Service SHALL persist each AuditLog entry with the following fields: a unique UUID primary key, `actorId` (UUID of the User), `actorRole` (one of `borrower`, `officer`, `manager`, `admin`), `actorName` (display name at time of event), `action` (string constant), `entityType` (one of `LoanApplication`, `KYCProfile`, `KYCDocument`, `User`, `LoanProduct`), `entityId` (UUID of the affected Entity), `entityRef` (human-readable label, e.g., application number or borrower name), `ipAddress` (nullable string), `deviceInfo` (nullable string), `beforeState` (nullable JSON), `afterState` (nullable JSON), and `createdAt` (timestamp with timezone, set by the database).
2. THE Audit_Service SHALL set `createdAt` using the database server clock, not the application clock.
3. THE Audit_Service SHALL store `beforeState` and `afterState` only for mutation events; read-only events SHALL have both fields set to null.
4. IF the `actorId` references a deleted user, THEN THE Audit_Service SHALL retain the AuditLog entry with the original `actorId` and `actorName` values intact.

---

### Requirement 2: Non-Blocking Audit Logging

**User Story:** As a loan officer, I want my actions to complete normally even if the audit system encounters an error, so that a logging failure never blocks my work.

#### Acceptance Criteria

1. WHEN an auditable event occurs, THE Audit_Service SHALL write the AuditLog entry asynchronously after the primary database operation completes successfully.
2. IF the AuditLog write fails, THEN THE Audit_Service SHALL log the error to the application error log and SHALL NOT propagate the error to the HTTP response.
3. THE Audit_Service SHALL complete the AuditLog write attempt within 5 seconds before timing out and logging a timeout error.

---

### Requirement 3: KYC Event Logging

**User Story:** As a system administrator, I want every KYC-related action to be recorded, so that I can audit the full document verification lifecycle for any borrower.

#### Acceptance Criteria

1. WHEN a borrower uploads a KYC document, THE Audit_Service SHALL create an AuditLog entry with `action` = `KYC_DOCUMENT_UPLOADED`, `entityType` = `KYCDocument`, and `afterState` containing `documentType` and `kycProfileId`.
2. WHEN a borrower reupload a KYC document, THE Audit_Service SHALL create an AuditLog entry with `action` = `KYC_DOCUMENT_REUPLOADED`, `entityType` = `KYCDocument`, `beforeState` containing the previous `verificationStatus`, and `afterState` containing the new `documentType`.
3. WHEN an officer approves a KYC document, THE Audit_Service SHALL create an AuditLog entry with `action` = `KYC_DOCUMENT_APPROVED`, `entityType` = `KYCDocument`, `beforeState` containing `verificationStatus: "pending"`, and `afterState` containing `verificationStatus: "approved"`.
4. WHEN an officer rejects a KYC document, THE Audit_Service SHALL create an AuditLog entry with `action` = `KYC_DOCUMENT_REJECTED`, `entityType` = `KYCDocument`, `beforeState` containing `verificationStatus: "pending"`, and `afterState` containing `verificationStatus: "rejected"` and `officerNotes`.
5. WHEN an officer requests a KYC document reupload, THE Audit_Service SHALL create an AuditLog entry with `action` = `KYC_REUPLOAD_REQUESTED`, `entityType` = `KYCDocument`, and `afterState` containing `reuploadRequired: true` and `officerNotes`.
6. WHEN an officer approves the overall KYC profile, THE Audit_Service SHALL create an AuditLog entry with `action` = `KYC_APPROVED`, `entityType` = `KYCProfile`, `beforeState` containing the previous `overallStatus`, and `afterState` containing `overallStatus: "verified"`.
7. WHEN an officer rejects the overall KYC profile, THE Audit_Service SHALL create an AuditLog entry with `action` = `KYC_REJECTED`, `entityType` = `KYCProfile`, `beforeState` containing the previous `overallStatus`, and `afterState` containing `overallStatus: "rejected"`.

---

### Requirement 4: Loan Application Event Logging

**User Story:** As a system administrator, I want every state transition of a loan application to be recorded, so that I can trace the full decision history of any loan.

#### Acceptance Criteria

1. WHEN a borrower creates a loan application, THE Audit_Service SHALL create an AuditLog entry with `action` = `LOAN_APPLICATION_CREATED`, `entityType` = `LoanApplication`, and `afterState` containing `status: "draft"`, `loanType`, and `requestedAmount`.
2. WHEN a borrower submits a loan application, THE Audit_Service SHALL create an AuditLog entry with `action` = `LOAN_APPLICATION_SUBMITTED`, `entityType` = `LoanApplication`, `beforeState` containing `status: "draft"`, and `afterState` containing `status: "submitted"`.
3. WHEN an officer escalates a loan application to a manager, THE Audit_Service SHALL create an AuditLog entry with `action` = `LOAN_ESCALATED`, `entityType` = `LoanApplication`, `beforeState` containing the previous `status`, `afterState` containing `status: "escalated"`, and `afterState` including `officerRemarks` if provided.
4. WHEN an officer sends a loan application back to the borrower, THE Audit_Service SHALL create an AuditLog entry with `action` = `LOAN_SENT_BACK_TO_BORROWER`, `entityType` = `LoanApplication`, `beforeState` containing the previous `status`, `afterState` containing `status: "draft"`, and `afterState` including `officerRemarks` if provided.
5. WHEN a manager disburses a loan, THE Audit_Service SHALL create an AuditLog entry with `action` = `LOAN_DISBURSED`, `entityType` = `LoanApplication`, `beforeState` containing `status: "escalated"`, and `afterState` containing `status: "disbursed"`, `approvedAmount`, and `interestRate`.
6. WHEN a manager rejects a loan application, THE Audit_Service SHALL create an AuditLog entry with `action` = `LOAN_REJECTED`, `entityType` = `LoanApplication`, `beforeState` containing `status: "escalated"`, `afterState` containing `status: "rejected"`, and `afterState` including `managerRemarks` if provided.
7. WHEN a manager sends a loan application back to an officer, THE Audit_Service SHALL create an AuditLog entry with `action` = `LOAN_SENT_BACK_TO_OFFICER`, `entityType` = `LoanApplication`, `beforeState` containing `status: "escalated"`, `afterState` containing `status: "under_review"`, and `afterState` including `managerRemarks` if provided.

---

### Requirement 5: User and Authentication Event Logging

**User Story:** As a system administrator, I want login, logout, and credential change events to be recorded, so that I can detect unauthorized access and track account security changes.

#### Acceptance Criteria

1. WHEN a borrower or employee successfully logs in, THE Audit_Service SHALL create an AuditLog entry with `action` = `USER_LOGIN`, `entityType` = `User`, `entityId` equal to the authenticated user's UUID, `ipAddress` extracted from the request, and `deviceInfo` extracted from the `User-Agent` header.
2. WHEN a borrower or employee logs out, THE Audit_Service SHALL create an AuditLog entry with `action` = `USER_LOGOUT`, `entityType` = `User`, and `entityId` equal to the authenticated user's UUID.
3. WHEN an employee successfully changes their password, THE Audit_Service SHALL create an AuditLog entry with `action` = `PASSWORD_CHANGED`, `entityType` = `User`, and `entityId` equal to the authenticated employee's UUID. THE Audit_Service SHALL NOT include any password values in `beforeState` or `afterState`.
4. WHEN a password reset is completed via the forgot-password flow, THE Audit_Service SHALL create an AuditLog entry with `action` = `PASSWORD_RESET`, `entityType` = `User`, and `entityId` equal to the affected user's UUID. THE Audit_Service SHALL NOT include any password values in `beforeState` or `afterState`.

---

### Requirement 6: Admin Event Logging

**User Story:** As a system administrator, I want all administrative actions to be recorded, so that I can maintain accountability for configuration and user management changes.

#### Acceptance Criteria

1. WHEN an admin changes a bank employee's status (active, suspended, or deactivated), THE Audit_Service SHALL create an AuditLog entry with `action` = `USER_STATUS_CHANGED`, `entityType` = `User`, `beforeState` containing the previous `status`, and `afterState` containing the new `status`.
2. WHEN an admin changes a bank employee's role, THE Audit_Service SHALL create an AuditLog entry with `action` = `USER_ROLE_CHANGED`, `entityType` = `User`, `beforeState` containing the previous `role`, and `afterState` containing the new `role`.
3. WHEN an admin creates a new bank employee account, THE Audit_Service SHALL create an AuditLog entry with `action` = `USER_CREATED`, `entityType` = `User`, and `afterState` containing `name`, `email`, and `role`.
4. WHEN an admin updates a loan product configuration, THE Audit_Service SHALL create an AuditLog entry with `action` = `LOAN_CONFIG_UPDATED`, `entityType` = `LoanProduct`, `beforeState` containing the previous values of all modified fields, and `afterState` containing the new values of all modified fields.

---

### Requirement 7: Audit Log Query API

**User Story:** As a system administrator, I want to retrieve audit logs with flexible filtering and pagination, so that I can efficiently investigate specific events without loading the entire log.

#### Acceptance Criteria

1. THE Admin_Audit_API SHALL expose a `GET /api/v1/admin/audit-logs` endpoint accessible only to authenticated users with the `admin` role.
2. WHEN the `GET /api/v1/admin/audit-logs` endpoint is called, THE Admin_Audit_API SHALL return a paginated response containing an array of AuditLog entries, a `total` count, a `page` number, and a `pageSize` number.
3. THE Admin_Audit_API SHALL support the following optional query parameters: `page` (integer, default 1), `pageSize` (integer, default 20, maximum 100), `actorId` (UUID string), `actorRole` (one of `borrower`, `officer`, `manager`, `admin`), `action` (string), `entityType` (one of `LoanApplication`, `KYCProfile`, `KYCDocument`, `User`, `LoanProduct`), `entityId` (UUID string), `startDate` (ISO 8601 date string), and `endDate` (ISO 8601 date string).
4. WHEN multiple filter parameters are provided, THE Admin_Audit_API SHALL apply all filters with AND logic.
5. THE Admin_Audit_API SHALL return results ordered by `createdAt` descending (most recent first).
6. IF `pageSize` exceeds 100, THEN THE Admin_Audit_API SHALL return a 400 error with a descriptive message.
7. IF `startDate` is after `endDate`, THEN THE Admin_Audit_API SHALL return a 400 error with a descriptive message.

---

### Requirement 8: Audit Log Immutability

**User Story:** As a compliance officer, I want audit log entries to be read-only, so that the integrity of the audit trail cannot be compromised.

#### Acceptance Criteria

1. THE Admin_Audit_API SHALL NOT expose any endpoint that allows updating or deleting AuditLog entries.
2. THE Audit_Service SHALL NOT provide any method that updates or deletes an existing AuditLog entry.
3. WHILE the application is running, THE Audit_Service SHALL only write new AuditLog entries; it SHALL NOT modify existing ones.

---

### Requirement 9: Admin App Audit Log Display

**User Story:** As a system administrator, I want to view, search, and filter audit logs in the admin iOS app, so that I can investigate events quickly from any location.

#### Acceptance Criteria

1. WHEN the AdminAuditLogView loads, THE AdminViewModel SHALL fetch audit logs from `GET /api/v1/admin/audit-logs` and populate the `auditLogs` array.
2. WHEN the admin applies a filter (entity type, actor role, or date range), THE AdminViewModel SHALL send the corresponding query parameters to the Admin_Audit_API and replace the `auditLogs` array with the filtered results.
3. WHEN the admin enters text in the search field, THE AdminAuditLogView SHALL filter the locally loaded `auditLogs` array by matching against `actorName`, `action`, `entityRef`, and `details` fields.
4. THE AdminAuditLogView SHALL display each AuditLog entry showing `actorName`, `actorRole`, `action`, `entityRef`, and a relative timestamp.
5. WHEN the admin taps an AuditLog entry, THE AdminAuditLogView SHALL expand the entry to show the full `createdAt` timestamp, `entityType`, `entityRef`, and `details` (a human-readable summary derived from `beforeState` and `afterState`).
6. IF the Admin_Audit_API returns an error, THEN THE AdminViewModel SHALL retain the previously loaded `auditLogs` array and display a non-blocking error toast.
7. THE AdminAuditLogView SHALL display a count of filtered results versus total loaded results.
