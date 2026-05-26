# 📚 LMS Backend API Documentation

**Base URL**: `Backend deploy to aws 

`https://beautiful-increasing-evaluated-gotten.trycloudflare.com/api/v1`

- The API version (`v1`) is prefixed to all routes.

---

## 🔐 Authentication & Authorization

All protected routes require a **Bearer** token in the `Authorization` header:

```
Authorization: Bearer <access_token>
```

---

## 📋 Endpoints

### 1️⃣ Borrower Registration (OTP Generation)
- **URL**: `/borrower/register`
- **Method**: `POST`
- **Body**:
  ```json
  {
    "email": "user@example.com",
    "password": "PlainTextPassword",
    "firstName": "John",
    "middleName": "M",
    "lastName": "Doe",
    "dateOfBirth": "1990-01-01T00:00:00.000Z",
    "gender": "Male",
    "educationQualification": "B.Tech",
    "nationality": "Indian",
    "phone": "9876543210"
  }
  ```
- **Description**: Creates a pending user, generates a 6‑digit OTP, stores it in Redis (with DB fallback) and emails it. In non‑production the OTP is returned for testing.
- **Success Response** (`201`):
  ```json
  {
    "status": "success",
    "data": {
      "message": "OTP sent to email. Please verify to complete registration.",
      "devOtp": "123456"   // only when NODE_ENV !== 'production'
    }
  }
  ```
- **Error Responses**: `400` (validation), `409` (user already exists).

### 2️⃣ Verify Registration OTP & Create Account
- **URL**: `/borrower/verify-otp`
- **Method**: `POST`
- **Body**:
  ```json
  {"email": "user@example.com", "otp": "123456"}
  ```
- **Success Response** (`200`):
  ```json
  {
    "status": "success",
    "data": {
      "user": {
        "id": "uuid",
        "email": "user@example.com",
        "name": "John Doe",
        "role": "borrower",
        "image": "https://ui-avatars.com/..."
      },
      "tokens": {
        "accessToken": "<jwt>",
        "refreshToken": "<jwt>"
      }
    }
  }
  ```
- **Errors**: `400` (invalid/expired OTP).

### 3️⃣ Borrower Login
- **URL**: `/borrower/login`
- **Method**: `POST`
- **Body**:
  ```json
  {"email": "user@example.com", "password": "PlainTextPassword"}
  ```
- **Success Response** (`200`): Same shape as Verify OTP (user + tokens).
- **Errors**: `401` (invalid credentials).

### 4️⃣ Employee Login
- **URL**: `/employee/login`
- **Method**: `POST`
- **Body**: Same as borrower login.
- **Success Response** (`200`): Returns employee user payload with role (`officer`,`manager`,`admin`).
- **Errors**: `401`.

### 5️⃣ Refresh Token
- **URL**: `/auth/refresh`
- **Method**: `POST`
- **Body**:
  ```json
  {"refreshToken": "<refresh_jwt>"}
  ```
- **Success Response** (`200`):
  ```json
  {"status":"success","data":{"accessToken":"<new_access>","refreshToken":"<new_refresh>"}}
  ```
- **Errors**: `401` (invalid/expired refresh token).

### 6️⃣ Logout
- **URL**: `/auth/logout`
- **Method**: `POST`
- **Headers**: `Authorization: Bearer <access_token>`
- **Description**: No server‑side state is stored; the client should discard the tokens.
- **Response** (`200`): `{ "status": "success", "data": { "message": "Logged out" } }`

### 7️⃣ Request Password Reset (Borrower & Employee)
- **URLs**: `/borrower/forget-password` | `/employee/forget-password`
- **Method**: `POST`
- **Body**:
  ```json
  {"email": "user@example.com"}
  ```
- **Description**: Generates a 6-digit OTP and sends it via email.
- **Success** (`200`): `{ "status": "success", "data": { "message": "Password reset OTP sent to email.", "devOtp": "123456" } }`

### 8️⃣ Verify Password Reset OTP (Borrower & Employee)
- **URLs**: `/borrower/verify-forgot-password-otp` | `/employee/verify-forgot-password-otp`
- **Method**: `POST`
- **Body**:
  ```json
  {"email": "user@example.com", "otp": "123456"}
  ```
- **Description**: Verifies the OTP and returns a short-lived JWT token to be used for the password reset.
- **Success** (`200`): `{ "status": "success", "data": { "message": "OTP verified successfully.", "token": "<jwt_reset_token>" } }`

### 9️⃣ Reset Password (Borrower & Employee)
- **URLs**: `/borrower/change-password` | `/employee/change-password`
- **Method**: `POST`
- **Headers**: `Authorization: Bearer <jwt_reset_token>`
- **Body**:
  ```json
  {"newPassword": "NewSecret123"}
  ```
- **Success** (`200`): `{ "status": "success", "data": { "message": "Password updated successfully" } }`

---

## 📦 Common Response Envelope
All endpoints return a JSON object with the following shape:
```json
{
  "status": "success" | "error",
  "data": { /* endpoint‑specific payload */ },
  "message": "Human readable description"
}
```
Errors include an `error` field with `code` and `message`.