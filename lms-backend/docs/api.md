# LMS Backend API Documentation Index

This folder now contains route-specific API docs for the backend.

## Base URL

https://beautiful-increasing-evaluated-gotten.trycloudflare.com/api/v1

## Quick start

- Public health check: `GET /health`
- API root: `GET /`
- Authenticated requests use `Authorization: Bearer <access_token>`.

## Documentation Files

1. [authentication.md](authentication.md) — public authentication, borrower login, password reset, employee login, and borrower self-service account routes.
2. [borrower-portal.md](borrower-portal.md) — applications, KYC, loans, letters, and loan products.
3. [admin-operations.md](admin-operations.md) — admin management, branch control, stats, loan products, and audit logs.
4. [officer-manager.md](officer-manager.md) — officer, manager, messaging, and notification workflows.
5. [utility-and-uploads.md](utility-and-uploads.md) — pincode lookup and file upload helpers.

## Notes

- The route prefix is `/api/v1` for all documented endpoints.
- Route-specific docs are intentionally split to make the backend contract easier to review and maintain.
