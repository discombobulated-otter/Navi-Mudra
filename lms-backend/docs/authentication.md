# Authentication and Borrower Access

This document covers the public authentication routes and borrower self-service endpoints under `/api/v1`.

## Base URL

https://beautiful-increasing-evaluated-gotten.trycloudflare.com/api/v1

## Authentication

- Public routes do not require a token.
- Protected routes require `Authorization: Bearer <access_token>`.
- Refresh-token and password-reset flows use short-lived JWTs returned by the API.

## Route Summary

| Method | Path | Role | Notes |
| --- | --- | --- | --- |
| POST | `/borrower/register` | Public | Starts borrower registration and sends OTP |
| POST | `/borrower/verify-otp` | Public | Verifies OTP and issues access/refresh tokens |
| POST | `/borrower/login` | Public | Borrower login |
| POST | `/borrower/forget-password` | Public | Sends password-reset OTP |
| POST | `/borrower/verify-forgot-password-otp` | Public | Verifies reset OTP |
| POST | `/borrower/change-password` | Public | Resets borrower password using reset token |
| GET | `/borrower/branches` | Public | Returns branch metadata |
| POST | `/employee/login` | Public | Employee login |
| POST | `/employee/change-password` | Employee | Changes employee password |
| POST | `/employee/change-password-auth` | Employee | Authenticated employee password change |
| POST | `/employee/forget-password` | Public | Sends employee reset OTP |
| POST | `/employee/verify-forgot-password-otp` | Public | Verifies OTP for employee reset |
| POST | `/employee/reset-password` | Public | Resets employee password |
| POST | `/auth/refresh` | Public | Refresh access token |
| POST | `/auth/logout` | Authenticated user | Invalidates local session on client |
| GET | `/auth/me` | Authenticated user | Returns current authenticated user |
| POST | `/user/deactivate-request` | Borrower | Requests account deactivation |

## Request / Response Contract

For every POST/PUT/PATCH route below, use the dummy body shown. The API usually returns the standard envelope `{ status, data, message }` and the success status is listed in the final column.

| Route | Dummy request body | Expected success response | Expected status code |
| --- | --- | --- | --- |
| POST `/borrower/register` | `{ "email": "john@example.com", "password": "StrongPass123", "firstName": "John", "lastName": "Doe", "phone": "9876543210" }` | `{ "status": "success", "data": { "message": "OTP sent to email...", "devOtp": "123456" }, "message": "OTP sent successfully" }` | `201` |
| POST `/borrower/verify-otp` | `{ "email": "john@example.com", "otp": "123456" }` | `{ "status": "success", "data": { "user": { "id": "uuid", "email": "john@example.com", "role": "borrower" }, "tokens": { "accessToken": "...", "refreshToken": "..." } }, "message": "OTP verified" }` | `200` |
| POST `/borrower/login` | `{ "email": "john@example.com", "password": "StrongPass123" }` | `{ "status": "success", "data": { "user": { "id": "uuid", "email": "john@example.com", "role": "borrower" }, "tokens": { "accessToken": "...", "refreshToken": "..." } }, "message": "Login successful" }` | `200` |
| POST `/borrower/forget-password` | `{ "email": "john@example.com" }` | `{ "status": "success", "data": { "message": "Password reset OTP sent to email.", "devOtp": "123456" }, "message": "OTP sent" }` | `200` |
| POST `/borrower/verify-forgot-password-otp` | `{ "email": "john@example.com", "otp": "123456" }` | `{ "status": "success", "data": { "message": "OTP verified successfully.", "token": "reset-jwt" }, "message": "OTP verified" }` | `200` |
| POST `/borrower/change-password` | `{ "newPassword": "NewStrongPass123" }` | `{ "status": "success", "data": { "message": "Password updated successfully" }, "message": "Password updated" }` | `200` |
| POST `/employee/login` | `{ "email": "officer@example.com", "password": "StrongPass123" }` | `{ "status": "success", "data": { "user": { "id": "uuid", "email": "officer@example.com", "role": "officer" }, "tokens": { "accessToken": "...", "refreshToken": "..." } }, "message": "Login successful" }` | `200` |
| POST `/employee/change-password` | `{ "currentPassword": "OldPass123", "newPassword": "NewStrongPass123" }` | `{ "status": "success", "data": { "message": "Password updated successfully" }, "message": "Password updated" }` | `200` |
| POST `/employee/forget-password` | `{ "email": "officer@example.com" }` | `{ "status": "success", "data": { "message": "Password reset OTP sent to email.", "devOtp": "123456" }, "message": "OTP sent" }` | `200` |
| POST `/employee/verify-forgot-password-otp` | `{ "email": "officer@example.com", "otp": "123456" }` | `{ "status": "success", "data": { "message": "OTP verified successfully.", "token": "reset-jwt" }, "message": "OTP verified" }` | `200` |
| POST `/employee/reset-password` | `{ "newPassword": "NewStrongPass123" }` | `{ "status": "success", "data": { "message": "Password updated successfully" }, "message": "Password updated" }` | `200` |
| POST `/auth/refresh` | `{ "refreshToken": "<refresh-token>" }` | `{ "status": "success", "data": { "accessToken": "...", "refreshToken": "..." }, "message": "Token refreshed" }` | `200` |
| POST `/auth/logout` | No body required | `{ "status": "success", "data": { "message": "Logged out" }, "message": "Logged out" }` | `200` |
| POST `/user/deactivate-request` | No body required | `{ "status": "success", "data": { "status": "deactivation_pending" }, "message": "Deactivation request submitted" }` | `200` |

## Notes

- The borrower registration and password-reset flows return a `devOtp` in non-production environments for easier testing.
- The `change-password` flow for borrowers uses the reset token returned by the OTP verification endpoint.
- Employee login may return roles such as `officer`, `manager`, or `admin` depending on the account.
