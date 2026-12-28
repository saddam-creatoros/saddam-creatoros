# CreatorOS V62 Release Notes

## Focus
Production hardening and real cloud asset upload.

## Major changes
1. S3/MinIO signed PUT upload is now real.
2. Upload completion verifies object existence and exact byte size.
3. Private signed download URLs are available.
4. Stripe webhook verification uses the raw request body and is idempotent.
5. Stripe customer/subscription IDs are persisted.
6. Checkout reuses the Stripe customer and passes subscription metadata.
7. Readiness endpoint checks database + object storage.
8. Upload size/type limits and sanitized object keys are enforced.
9. PostgreSQL schema migrated to V62.
10. Local development infrastructure is supplied with `docker-compose.v62.yml` (PostgreSQL + MinIO).

## Verification
- Node syntax check: production server
- Package JSON parse
- Static smoke test
- ZIP integrity

Flutter SDK was not available in this build environment, so Flutter compilation is not claimed.
