# LMS — Loan Management System

A full-stack loan management platform with a borrower iOS app, a bank operations iOS app, and a TypeScript/Express backend.

---

## Repository Structure

| Surface | Entry Point | Runtime Handoff |
|---|---|---|
| **Borrower app** | `lms/lms/lmsApp.swift` | `ContentView`, `SignInSignUpPage`, or post-sign-up KYC cover |
| **Admin app** | `lms-admin/lms-admin/lms_adminApp.swift` | `LoanOfficerTabView`, `ManagerTabView`, or `AdminTabView` |
| **Backend** | `lms-backend/src/server.ts` | Router tree in `routes/index.ts` |

---

## Borrower App

**Entry point:** `lms/lms/lmsApp.swift` — `struct lmsApp: App`

### Startup State

| Property | Type | Purpose |
|---|---|---|
| `dataStore` | `BorrowerDataStore` | Holds borrower session and seeded profile |
| `viewModel` | `BorrowerViewModel` | Drives the main borrower session |
| `showPostSignUpKYC` | `Bool` | Triggers full-screen KYC cover after sign-up |

### Bootstrap Flow

1. `init()` seeds a demo borrower profile into `BorrowerDataStore` and builds the initial `BorrowerViewModel` in a logged-out state.
2. `WindowGroup` renders either main borrower content or `SignInSignUpPage` based on session state.
3. The `.task` modifier calls `restoreSession()` on cold launch.
4. **Demo path** — if `TokenManager.shared.accessToken == "demo_access_token"`, local mock data is rehydrated and `viewModel.session.isLoggedIn` flips to `true`.
5. **Live path** — `restoreSession()` calls `NetworkService.shared.request(path: "auth/me")` and reconstructs session from the backend response.
6. Post sign-up: `showPostSignUpKYC` presents `KYCFormView` as a full-screen cover.

---

## Admin App

**Entry point:** `lms-admin/lms-admin/lms_adminApp.swift` — `struct lms_adminApp: App`

### Key Methods

| Method | Purpose |
|---|---|
| `handleSignInSuccess()` | Branches between dummy and real logins post-authentication |
| `roleBasedRootView(for:)` | Returns the correct root view for the employee's role |
| `restoreSession()` | Rehydrates session from `auth/me` when valid tokens exist |

### Bootstrap Flow

1. `WindowGroup` checks `dataStore.isSessionValid()` and `dataStore.currentSession`.
2. Valid sessions go through `roleBasedRootView(for:)` → `LoanOfficerTabView`, `ManagerTabView`, or `AdminTabView`.
3. Invalid sessions show `AdminSignInSignUpPage`.
4. Cold launch calls `restoreSession()` only when `TokenManager.shared.accessToken` does not start with `dummy-`.
5. **Dummy login** — creates a local `BankEmployee`, seeds role-specific mock data, and opens a session in `BankDataStore`.
6. **Real login** — calls `restoreSession()`, fetches `auth/me`, maps the profile into `BankEmployee`, and creates a session.

---

## Backend

### App Assembly — `src/app.ts`

Builds the Express application. Does **not** start the process.

| Middleware / Route | Purpose |
|---|---|
| `app.set('trust proxy', 1)` | Reads client IP through the first proxy |
| `helmet()` | Sets security headers |
| `cors({ origin, credentials })` | Enables credentialed browser access |
| `express.json()` | Parses JSON request bodies |
| `express.urlencoded({ extended: true })` | Parses URL-encoded request bodies |
| `pinoHttp` | Request logging with status-aware levels; suppresses `/health` |
| `GET /` | Welcome payload |
| `GET /health` | Health check payload |
| `POST /api/v1` | Mounts the full router tree |
| 404 handler | Converts unknown routes to `ApiError(HTTP_CODES.NOT_FOUND)` |
| `errorHandler` | Global error handler |

> **Note:** `apiLimiter` is imported but its registration line is commented out. The active pipeline does not apply rate limiting.

### Process Startup — `src/server.ts`

Owns the executable process, the listening socket, and shutdown.

| Value / Handler | Purpose |
|---|---|
| `PORT` | Read from `env.PORT`; passed to `app.listen` |
| `server` | Listener returned from `app.listen` |
| `unexpectedErrorHandler` | Shared handler for `uncaughtException` and `unhandledRejection` |

Shutdown sequence: `SIGTERM` / `SIGINT` → close server → `prisma.$disconnect()` → exit `0`.

### Router Registration — `src/routes/index.ts`

All routes are grouped under `/api/v1`.

| Router | Path | Auth Middleware | Responsibility |
|---|---|---|---|
| `borrowerRouter` | `/api/v1/borrower` | `validate` on each auth call | Registration, OTP, login, password reset |
| `employeeRouter` | `/api/v1/employee` | `validate` on each auth call | Employee login and password reset |
| `globalAuthRouter` | `/api/v1/auth` | `validate(refreshTokenSchema)` for refresh; `authenticate` for logout and me | Token refresh, logout, profile |
| `utilityRouter` | `/api/v1/utility` | Inline 6-digit pincode check | Pincode lookup via `api.postalpincode.in` |

---

## Backend Configuration

### Build Scripts — `package.json`

| Script | Command | Purpose |
|---|---|---|
| `start` | `node dist/server.js` | Runs the compiled backend |
| `dev` | `ts-node src/server.ts` | Runs directly from TypeScript |
| `build` | `tsc && tsc-alias` | Compiles TypeScript and rewrites path aliases |
| `lint` | `eslint src/` | Lints source files |
| `format` | `prettier --write src/` | Formats source files |
| `prisma:generate` | `prisma generate` | Generates Prisma client |
| `prisma:migrate` | `prisma migrate dev` | Runs development migrations |

### TypeScript — `tsconfig.json`

| Setting | Value |
|---|---|
| `target` | `ES2022` |
| `module` | `CommonJS` |
| `rootDir` / `outDir` | `./src` → `./dist` |
| `strict` | `true` |
| `baseUrl` / `paths` | `.` / `@/* → src/*` |

### ESLint — `.eslintrc.json`

| Setting | Value |
|---|---|
| Parser | `@typescript-eslint/parser` |
| Extends | `eslint:recommended`, `@typescript-eslint/recommended`, `prettier/recommended` |
| `prettier/prettier` | `error` |
| `@typescript-eslint/no-explicit-any` | `warn` |
| `@typescript-eslint/no-unused-vars` | `error` (args prefixed `_` are exempt) |

---

## Key Files

| File | Responsibility |
|---|---|
| `lms/lms/lmsApp.swift` | Borrower app entry point, session bootstrap, KYC presentation |
| `lms-admin/lms-admin/lms_adminApp.swift` | Admin app entry point, role-based routing, session restore |
| `lms-backend/src/app.ts` | Express app assembly, middleware chain, error handling |
| `lms-backend/src/server.ts` | Process startup, signal handling, Prisma disconnect |
| `lms-backend/src/routes/index.ts` | Router tree mounted under `/api/v1` |
| `lms-backend/package.json` | Scripts, dependencies, compiled entry point |
| `lms-backend/tsconfig.json` | Compiler output, path aliases, source root |
| `lms-backend/.eslintrc.json` | Lint parser, plugins, rule set |
