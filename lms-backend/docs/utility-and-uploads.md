# Utility, Upload, and Support Routes

This document covers utility helpers and file-upload endpoints.

## Utility Routes

| Method | Path | Auth | Purpose |
| --- | --- | --- | --- |
| GET | `/utility/pincode/:code` | Public | Resolve pincode to city/state/country |

## Upload Routes

| Method | Path | Auth | Purpose |
| --- | --- | --- | --- |
| POST | `/upload/cloudinary` | Authenticated | Upload a file to Cloudinary |
| POST | `/upload/s3bucket` | Authenticated | Upload a file to S3 |
| GET | `/upload/s3bucket/:key` | Authenticated | Generate a signed URL for an uploaded file |

## Request / Response Contract

| Route | Dummy request body | Expected success response | Expected status code |
| --- | --- | --- | --- |
| GET `/utility/pincode/:code` | No body required; use `/utility/pincode/400001` | `{ "city": "Mumbai", "state": "Maharashtra", "country": "India" }` | `200` |
| POST `/upload/cloudinary` | `multipart/form-data` with `file=<binary>` | `{ "status": "success", "data": { "url": "https://res.cloudinary.com/..." }, "message": "File uploaded to Cloudinary successfully" }` | `200` |
| POST `/upload/s3bucket` | `multipart/form-data` with `file=<binary>` | `{ "status": "success", "data": { "filename": "uuid-document.pdf" }, "message": "File uploaded to S3 successfully" }` | `200` |
| GET `/upload/s3bucket/:key` | No body required; use `/upload/s3bucket/uuid-document.pdf` | `{ "status": "success", "data": { "url": "https://s3.amazonaws.com/..." }, "message": "S3 Presigned URL generated successfully" }` | `200` |

## Notes

- Upload routes expect `multipart/form-data` with a file field named `file`.
- Signed S3 URLs are useful for previewing or downloading stored documents.
- The pincode lookup uses the public India Post PIN code service.
