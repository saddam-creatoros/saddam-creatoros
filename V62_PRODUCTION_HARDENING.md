# CreatorOS V62 — Production Hardening + Real Cloud Upload

V62 upgrades V61 from a storage boundary into a real presigned-upload flow and hardens billing/auth/dependency readiness.

## Added
- Real S3-compatible presigned PUT URLs using `@aws-sdk/s3-request-presigner`.
- Asset completion endpoint verifies the object with `HeadObject` and checks exact file size.
- Signed private download URLs.
- Upload size/type validation and sanitized object keys.
- PostgreSQL schema additions for Stripe customer/subscription IDs and webhook idempotency.
- Stripe webhook raw-body verification is fixed by placing the webhook route before `express.json()`.
- Stripe customer reuse and subscription lifecycle handling.
- `/ready` dependency readiness endpoint.
- Safer timing-safe token comparisons.
- V62 environment template and database migration.

## Upload flow
1. Flutter sends file metadata to `POST /storage/presign`.
2. API creates a pending asset row and returns a short-lived signed PUT URL.
3. Flutter uploads the bytes directly to S3/MinIO; S3 credentials never reach Flutter.
4. Flutter calls `POST /storage/assets/:id/complete`.
5. API checks object existence and exact size, then marks asset `ready`.
6. Flutter requests `GET /storage/assets/:id/download` for a short-lived signed GET URL.

## Production notes
- This is a production infrastructure foundation, not a deployed cloud service. Real PostgreSQL/S3/Stripe credentials are still required.
- For very large media, use S3 multipart uploads rather than a single PUT. V62 keeps the single-PUT path bounded by `MAX_UPLOAD_BYTES`.
- Set a restricted `CORS_ORIGIN`; do not leave `*` in production.
- Use HTTPS/TLS and a strong random `CREATOROS_JWT_SECRET`.
- Stripe webhook endpoint must be configured in Stripe and its signing secret set.
- S3 bucket should be private; only presigned URLs should expose objects.
- Run `npm install` then `npm run db:init` with a configured `DATABASE_URL`.
- Start with `npm run production`.

## Endpoints
- GET `/health`
- GET `/ready`
- POST `/auth/register`
- POST `/auth/login`
- GET `/auth/me`
- GET/POST/PUT/DELETE `/projects...`
- POST `/storage/presign`
- POST `/storage/assets/:id/complete`
- GET `/storage/assets/:id/download`
- GET `/storage/assets`
- GET `/billing/entitlement`
- POST `/billing/checkout-session`
- POST `/billing/webhook`
