# Officer and Manager Operations

This file covers officer and manager workflows that operate on applications, KYC, messages, and notifications.

## Officer Routes

| Method | Path | Auth | Purpose |
| --- | --- | --- | --- |
| GET | `/officer/kyc` | Officer | List assigned KYC cases |
| GET | `/officer/kyc/:kycId` | Officer | Fetch KYC details |
| PATCH | `/officer/kyc/document/:documentId` | Officer | Update document verification status |
| PATCH | `/officer/kyc/:kycId/status` | Officer | Update KYC profile status |
| GET | `/officer/applications` | Officer | List officer-assigned applications |
| GET | `/officer/applications/:id` | Officer | Fetch application details |
| PATCH | `/officer/applications/:id/escalate` | Officer | Escalate an application to manager |
| PATCH | `/officer/applications/:id/send-back` | Officer | Send application back to borrower |
| PATCH | `/officer/applications/document/:id` | Officer | Verify a document on an application |
| POST | `/officer/applications/:id/sanction` | Officer | Generate sanction letter |
| GET | `/officer/messages` | Officer | List conversations |
| GET | `/officer/messages/:applicationId` | Officer | Get messages for an application |

## Manager Routes

| Method | Path | Auth | Purpose |
| --- | --- | --- | --- |
| GET | `/manager/applications/officers` | Manager | List officers |
| GET | `/manager/applications/all` | Manager | List all applications |
| GET | `/manager/applications/reports` | Manager | Get reports |
| GET | `/manager/applications` | Manager | List escalated applications |
| GET | `/manager/applications/:id` | Manager | Fetch application detail |
| PATCH | `/manager/applications/:id/disburse` | Manager | Disburse the application |
| PATCH | `/manager/applications/:id/reject` | Manager | Reject the application |
| PATCH | `/manager/applications/:id/send-back` | Manager | Send the application back |

## Borrower Messaging

| Method | Path | Auth | Purpose |
| --- | --- | --- | --- |
| GET | `/borrower/messages/:applicationId` | Borrower | View borrower messages for an application |

## Notifications

| Method | Path | Auth | Purpose |
| --- | --- | --- | --- |
| GET | `/notifications` | Authenticated user | List notifications |
| GET | `/notifications/unread-count` | Authenticated user | Get unread count |
| PUT | `/notifications/read-all` | Authenticated user | Mark all as read |
| PUT | `/notifications/:id/read` | Authenticated user | Mark one notification as read |
| DELETE | `/notifications` | Authenticated user | Clear notifications |
| POST | `/notifications/device-token` | Authenticated user | Save device token |

## Request / Response Contract

Use the dummy bodies below for POST/PATCH/PUT routes. The API returns the standard success envelope `{ status, data, message }`.

| Route | Dummy request body | Expected success response | Expected status code |
| --- | --- | --- | --- |
| PATCH `/officer/kyc/document/:documentId` | `{ "verificationStatus": "approved", "officerNotes": "Document verified" }` | `{ "status": "success", "data": { "id": "doc_1" }, "message": "Document updated" }` | `200` |
| PATCH `/officer/kyc/:kycId/status` | `{ "status": "verified" }` | `{ "status": "success", "data": { "id": "kyc_1", "status": "verified" }, "message": "KYC status updated" }` | `200` |
| PATCH `/officer/applications/:id/escalate` | `{ "reason": "Needs manager review" }` | `{ "status": "success", "data": { "id": "app_1" }, "message": "Application escalated" }` | `200` |
| PATCH `/officer/applications/:id/send-back` | `{ "reason": "Missing income proof" }` | `{ "status": "success", "data": { "id": "app_1" }, "message": "Application sent back" }` | `200` |
| PATCH `/officer/applications/document/:id` | `{ "verified": true }` | `{ "status": "success", "data": { "id": "doc_1" }, "message": "Document verified" }` | `200` |
| POST `/officer/applications/:id/sanction` | `{ "sanctionAmount": 450000 }` | `{ "status": "success", "data": { "letterId": "letter_1" }, "message": "Sanction letter generated" }` | `201` |
| PATCH `/manager/applications/:id/disburse` | `{ "disbursedAt": "2026-06-04T10:00:00Z" }` | `{ "status": "success", "data": { "id": "app_1", "status": "disbursed" }, "message": "Application disbursed" }` | `200` |
| PATCH `/manager/applications/:id/reject` | `{ "reason": "Failed KYC verification" }` | `{ "status": "success", "data": { "id": "app_1", "status": "rejected" }, "message": "Application rejected" }` | `200` |
| PATCH `/manager/applications/:id/send-back` | `{ "reason": "Awaiting borrower clarification" }` | `{ "status": "success", "data": { "id": "app_1" }, "message": "Application sent back" }` | `200` |
| PUT `/notifications/:id/read` | No body required | `{ "status": "success", "data": { "id": "notif_1" }, "message": "Notification marked as read" }` | `200` |
| POST `/notifications/device-token` | `{ "deviceToken": "android-device-token" }` | `{ "status": "success", "data": { "saved": true }, "message": "Device token saved" }` | `200` |

## Access Control

- Officer routes are protected with `authenticate` and `authorize(['officer'])`.
- Manager routes are protected with `authenticate` and `authorize(['manager'])`.
- Messaging and notification endpoints use the authenticated role of the current user.
