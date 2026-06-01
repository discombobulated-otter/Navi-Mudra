# Requirements Document

## Introduction

The Audit Trail feature adds a comprehensive, tamper-evident log of all significant actions performed across the Navi-Mudra Loan Management System. Every meaningful state change — from a borrower submitting KYC documents to a manager disbursing a loan — is recorded with actor identity, timestamp, and contextual metadata. The audit log is persisted in PostgreSQL via a new `AuditLog` Prisma model, exposed through a paginated, filterable admin API endpoint, and displayed in the existing `AdminAuditLogView` in the iOS admin app (replacing its current mock data).

## Glossary

- **AuditLog**: A database record capturing a single auditable action, including who performed it, what entity was affected, and when.
- **AuditService**: A backend TypeScript service responsible for writing `AuditLog` records to the database.
- **Actor**: The user who performed the action (borrower, officer, manager, or admin).
- **Entity**: The primary domain object affected by the action (KYC profile, loan application, or user account).
- **Action**: A discrete, named event that describes what happened (e.g., `KYC_SUBMITTED`, `LOAN_DISBURSED`).
- **EntityType**: A category grouping related entities — one of `KYC`, `APPLICATION`, or `USER`.
- **ActorRole**: The role of the actor at the time of the action — one of `borrower`, `officer`, `manager`, or `admin`.
- **Metadata**: A JSON object attached to an audit log entry containing action-specific supplementary data (e.g., rejection reason, approved amount).
- **AdminAuditLogView**: The existing SwiftUI view in the iOS admin app that displays audit log entries.
- **Pagination**: Server-side splitting of large result sets into pages using `page` and `limit` query parameters.

## Requirements

### Requirement 1: AuditLog Database Model

**User Story:** As a system architect, I want a dedicated `AuditLog` table in the database, so that all auditable events are stored persistently and can be queried efficiently.

#### Acceptance Criteria

1. THE Database SHALL contain an `AuditLog` model with the following fields: `id` (UUID, primary key), `action` (enum), `entityType` (enum), `entityId` (UUID string), `actorId` (UUID string), `actorRole` (string), `actorName` (string), `description` (string), `metadata` (JSON, optional), and `createdAt` (DateTime, default now).
2. THE `AuditLog` model SHALL define an `AuditAction` enum containing values for all auditable events: `KYC_SUBMITTED`, `KYC_DOCUMENT_VERIFIED`, `KYC_DOCUMENT_REJECTED`, `KYC_APPROVED`, `KYC_REJECTED`, `KYC_REUPLOAD_REQUESTED`, `LOAN_APPLICATION_CREATED`, `LOAN_APPLICATION_SUBMITTED`, `LOAN_ESCALATED_TO_MANAGER`, `LOAN_SENT_BACK_TO_BORROWER`, `LOAN_SENT_BACK_TO_OFFICER`, `LOAN_DISBURSED`, `LOAN_REJECTED`, `USER_CREATED`, `USER_DEACTIVATED`, and `USER_LOGIN`.
3. THE `AuditLog` model SHALL define an `AuditEntityType` enum containing values: `KYC`, `APPLICATION`, and `USER`.
4. THE Database SHALL create an index on `AuditLog.createdAt` to support efficient date-range queries.
5. THE Database SHALL create an index on `AuditLog.entityType` to support efficient filtering by entity type.

---

### Requirement 2: AuditService Backend

**User Story:** As a backend developer, I want a centralised `AuditService` with a `log()` method, so that any controller can record an audit event with a single function call without duplicating database logic.

#### Acceptance Criteria

1. THE `AuditService` SHALL expose a `log(params)` method that accepts `action`, `entityType`, `entityId`, `actorId`, `actorRole`, `actorName`, `description`, and an optional `metadata` object.
2. WHEN `AuditService.log()` is called, THE `AuditService` SHALL write a new `AuditLog` record to the database within the same request lifecycle.
3. IF the `AuditService.log()` database write fails, THEN THE `AuditService` SHALL log the error to the server console and allow the calling controller to continue without throwing an exception to the client.
4. THE `AuditService` SHALL be implemented as a singleton exported from `lms-backend/src/modules/audit/audit.service.ts`.

---

### Requirement 3: KYC Audit Logging

**User Story:** As a compliance officer, I want all KYC-related actions to be logged, so that I can trace the full verification history of any borrower's KYC profile.

#### Acceptance Criteria

1. WHEN a borrower submits KYC documents, THE `KYC_Controller` SHALL call `AuditService.log()` with action `KYC_SUBMITTED`, entityType `KYC`, and the borrower's KYC profile ID as `entityId`.
2. WHEN an officer approves a KYC document, THE `KycOfficerController` SHALL call `AuditService.log()` with action `KYC_DOCUMENT_VERIFIED`, entityType `KYC`, and the KYC profile ID as `entityId`.
3. WHEN an officer rejects a KYC document, THE `KycOfficerController` SHALL call `AuditService.log()` with action `KYC_DOCUMENT_REJECTED`, entityType `KYC`, and include the `officerNotes` in the `metadata` field.
4. WHEN an officer approves the overall KYC profile (sets status to `verified`), THE `KycOfficerController` SHALL call `AuditService.log()` with action `KYC_APPROVED`, entityType `KYC`, and the KYC profile ID as `entityId`.
5. WHEN an officer rejects the overall KYC profile (sets status to `rejected`), THE `KycOfficerController` SHALL call `AuditService.log()` with action `KYC_REJECTED`, entityType `KYC`, and the KYC profile ID as `entityId`.
6. WHEN an officer requests a document reupload (sets status to `reupload_required`), THE `KycOfficerController` SHALL call `AuditService.log()` with action `KYC_REUPLOAD_REQUESTED`, entityType `KYC`, and the KYC profile ID as `entityId`.

---

### Requirement 4: Loan Application Audit Logging

**User Story:** As a compliance officer, I want all loan application state transitions to be logged, so that I can reconstruct the complete decision history for any loan application.

#### Acceptance Criteria

1. WHEN a borrower creates a loan application (draft), THE `Application_Controller` SHALL call `AuditService.log()` with action `LOAN_APPLICATION_CREATED`, entityType `APPLICATION`, and the application ID as `entityId`.
2. WHEN a borrower submits a loan application, THE `Application_Controller` SHALL call `AuditService.log()` with action `LOAN_APPLICATION_SUBMITTED`, entityType `APPLICATION`, and the application ID as `entityId`.
3. WHEN an officer escalates an application to a manager, THE `ApplicationOfficerController` SHALL call `AuditService.log()` with action `LOAN_ESCALATED_TO_MANAGER`, entityType `APPLICATION`, and include `officerRemarks` in the `metadata` field.
4. WHEN an officer sends an application back to the borrower, THE `ApplicationOfficerController` SHALL call `AuditService.log()` with action `LOAN_SENT_BACK_TO_BORROWER`, entityType `APPLICATION`, and include `officerRemarks` in the `metadata` field.
5. WHEN a manager disburses a loan, THE `ApplicationManagerController` SHALL call `AuditService.log()` with action `LOAN_DISBURSED`, entityType `APPLICATION`, and include `approvedAmount` and `interestRate` in the `metadata` field.
6. WHEN a manager rejects an application, THE `ApplicationManagerController` SHALL call `AuditService.log()` with action `LOAN_REJECTED`, entityType `APPLICATION`, and include `managerRemarks` in the `metadata` field.
7. WHEN a manager sends an application back to the officer, THE `ApplicationManagerController` SHALL call `AuditService.log()` with action `LOAN_SENT_BACK_TO_OFFICER`, entityType `APPLICATION`, and include `managerRemarks` in the `metadata` field.

---

### Requirement 5: User Management Audit Logging

**User Story:** As a system administrator, I want all user account management actions to be logged, so that I can track who created or deactivated accounts and when.

#### Acceptance Criteria

1. WHEN an admin creates an employee account, THE `AdminController` SHALL call `AuditService.log()` with action `USER_CREATED`, entityType `USER`, and the new employee's user ID as `entityId`.
2. WHEN an admin creates a borrower account, THE `AdminController` SHALL call `AuditService.log()` with action `USER_CREATED`, entityType `USER`, and the new borrower's user ID as `entityId`.
3. WHEN an admin deactivates a user account (sets status to `deactivated`), THE `AdminController` SHALL call `AuditService.log()` with action `USER_DEACTIVATED`, entityType `USER`, and the affected user's ID as `entityId`.
4. WHERE login event logging is enabled, WHEN a user successfully authenticates, THE `Auth_Controller` SHALL call `AuditService.log()` with action `USER_LOGIN`, entityType `USER`, and the authenticated user's ID as `entityId`.

---

### Requirement 6: Admin Audit Log API Endpoint

**User Story:** As a system administrator, I want a paginated, filterable API endpoint for audit logs, so that the admin iOS app can retrieve and display audit history efficiently.

#### Acceptance Criteria

1. THE `Admin_Router` SHALL expose a `GET /api/v1/admin/audit-logs` endpoint accessible only to authenticated users with the `admin` role.
2. WHEN a request is made to `GET /api/v1/admin/audit-logs`, THE `AdminController` SHALL return a paginated list of `AuditLog` records ordered by `createdAt` descending.
3. WHEN the `entityType` query parameter is provided, THE `AdminController` SHALL filter results to only include logs matching that entity type.
4. WHEN the `actorRole` query parameter is provided, THE `AdminController` SHALL filter results to only include logs where the actor's role matches.
5. WHEN the `startDate` query parameter is provided, THE `AdminController` SHALL filter results to only include logs with `createdAt` greater than or equal to the provided date.
6. WHEN the `endDate` query parameter is provided, THE `AdminController` SHALL filter results to only include logs with `createdAt` less than or equal to the provided date.
7. WHEN the `page` query parameter is provided, THE `AdminController` SHALL return the corresponding page of results using 1-based page numbering.
8. WHEN the `limit` query parameter is provided, THE `AdminController` SHALL use it as the page size, with a maximum allowed value of 100 and a default value of 20.
9. THE `AdminController` SHALL include `totalCount`, `page`, `limit`, and `totalPages` in the response alongside the `data` array.
10. IF an invalid filter value is provided (e.g., an unrecognised `entityType`), THEN THE `AdminController` SHALL return a 400 Bad Request response with a descriptive error message.

---

### Requirement 7: Admin iOS Audit Log Display

**User Story:** As a system administrator, I want the audit log screen in the iOS admin app to display real data from the API, so that I can monitor system activity in real time.

#### Acceptance Criteria

1. THE `AdminViewModel` SHALL expose a `loadAuditLogs()` async method that fetches data from `GET /api/v1/admin/audit-logs` and populates the `auditLogs` array.
2. WHEN `AdminAuditLogView` appears, THE `AdminAuditLogView` SHALL call `viewModel.loadAuditLogs()` to fetch the initial page of audit logs.
3. WHEN the user scrolls to the end of the audit log list, THE `AdminAuditLogView` SHALL call `viewModel.loadAuditLogs()` to fetch the next page and append results to the existing list.
4. WHEN the user changes a filter (entityType, actorRole, or date range), THE `AdminAuditLogView` SHALL reset the page to 1 and call `viewModel.loadAuditLogs()` with the updated filters.
5. WHILE audit logs are loading, THE `AdminAuditLogView` SHALL display a loading indicator.
6. IF the network request fails, THEN THE `AdminAuditLogView` SHALL display an error message and provide a retry option.
7. THE `AdminViewModel` SHALL map the API response fields (`action`, `entityType`, `actorRole`, `actorName`, `description`, `metadata`, `createdAt`) to the existing `AdminAuditEntry` model used by `AdminAuditLogView`.
8. THE `AdminViewModel` SHALL map the API `entityType` string values (`KYC`, `APPLICATION`, `USER`) to the existing `AuditEntityType` enum cases (`kyc`, `application`, `user`).
9. THE `AdminViewModel` SHALL map the API `actorRole` string values (`borrower`, `officer`, `manager`, `admin`) to the existing `AuditActorRole` enum cases.
