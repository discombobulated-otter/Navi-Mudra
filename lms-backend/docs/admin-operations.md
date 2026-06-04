# Admin, Audit, and User Management Routes

This file documents the admin-only management endpoints under `/api/v1/admin`.

## Admin Routes

| Method | Path | Auth | Purpose |
| --- | --- | --- | --- |
| POST | `/admin/employees` | Admin | Invite or create an employee |
| GET | `/admin/employees` | Admin | List employees |
| PATCH | `/admin/employees/:id/status` | Admin | Update employee status |
| POST | `/admin/borrowers` | Admin | Invite or create a borrower |
| GET | `/admin/borrowers` | Admin | List borrowers |
| PATCH | `/admin/borrowers/:id/status` | Admin | Update borrower status |
| GET | `/admin/users/search` | Admin | Search users |
| DELETE | `/admin/users/:id` | Admin | Permanently delete a user |
| POST | `/admin/branches` | Admin | Create a branch |
| GET | `/admin/branches` | Admin | List branches |
| PUT | `/admin/branches/:id` | Admin | Update a branch |
| DELETE | `/admin/branches/:id` | Admin | Delete a branch |
| GET | `/admin/stats` | Admin | Fetch dashboard statistics |
| GET | `/admin/loan-products` | Admin | List loan products |
| PATCH | `/admin/loan-products/:id` | Admin | Update loan product details |

## Audit Routes

| Method | Path | Auth | Purpose |
| --- | --- | --- | --- |
| GET | `/admin/audit-logs` | Admin | List audit logs |
| GET | `/admin/audit-logs/export` | Admin | Export audit logs |

## Request / Response Contract

Use the dummy bodies below for POST/PATCH/PUT routes. The expected success envelope is `{ status, data, message }`.

| Route | Dummy request body | Expected success response | Expected status code |
| --- | --- | --- | --- |
| POST `/admin/employees` | `{ "name": "Asha Rao", "email": "asha@example.com", "role": "officer", "branch": "Mumbai" }` | `{ "status": "success", "data": { "id": "emp_1" }, "message": "Employee invited" }` | `201` |
| POST `/admin/borrowers` | `{ "firstName": "Ravi", "lastName": "Sharma", "email": "ravi@example.com", "phone": "9999999999" }` | `{ "status": "success", "data": { "id": "borrower_1" }, "message": "Borrower invited" }` | `201` |
| PATCH `/admin/employees/:id/status` | `{ "status": "active" }` | `{ "status": "success", "data": { "id": "emp_1", "status": "active" }, "message": "Employee status updated" }` | `200` |
| PATCH `/admin/borrowers/:id/status` | `{ "status": "suspended" }` | `{ "status": "success", "data": { "email": "ravi@example.com", "name": "Ravi Sharma" }, "message": "Borrower status updated to suspended" }` | `200` |
| POST `/admin/branches` | `{ "ifscCode": "SBIN0001234", "name": "Andheri Branch", "city": "Mumbai", "state": "MH" }` | `{ "status": "success", "data": { "id": "branch_1" }, "message": "Branch created successfully" }` | `201` |
| PUT `/admin/branches/:id` | `{ "name": "Andheri East Branch", "city": "Mumbai" }` | `{ "status": "success", "data": { "id": "branch_1" }, "message": "Branch updated successfully" }` | `200` |
| PATCH `/admin/loan-products/:id` | `{ "interestRate": 11.5, "maxAmount": 1000000 }` | `{ "status": "success", "data": { "id": "product_1" }, "message": "Loan product updated" }` | `200` |

## Access Control

- All routes under `/admin` are protected with `authenticate` and `requireRole('admin')`.
- Audit routes are mounted under the admin router, so they inherit the same admin protection.
