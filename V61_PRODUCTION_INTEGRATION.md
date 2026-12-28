# CreatorOS V61 — Production Integration

V61 moves the MVP from local JSON persistence toward deployable infrastructure.

## Added
- PostgreSQL schema for users, projects, and assets.
- Production API on port 8096.
- Object-storage boundary using S3-compatible storage.
- Asset ownership metadata in PostgreSQL.
- Stripe subscription checkout + webhook adapter.
- Production Flutter API client.
- Environment template for deployment.

## Architecture
Flutter → Production API → PostgreSQL
                       ├→ S3-compatible Object Storage
                       └→ Stripe Billing

## Important
The implementation intentionally does **not** embed cloud credentials in Flutter. The mobile/web client only receives controlled storage metadata and should use a secure presigned-upload endpoint in the deployment layer.

Stripe remains disabled until STRIPE_* environment variables are configured. S3 remains disabled until S3_* variables are configured.

## Setup
1. Create PostgreSQL database.
2. Run `psql "$DATABASE_URL" -f schema-v61.sql`.
3. Install Node dependencies with `npm install`.
4. Configure `.env.production` from `.env.production.example`.
5. Start `npm run production`.
6. Configure Stripe webhook endpoint at `/billing/webhook`.
7. Replace the placeholder storage presign response with your deployment's signed PUT implementation before accepting production uploads.

## Security
- Use a long random JWT secret.
- Use TLS in production.
- Restrict CORS to the production app domain.
- Never expose S3 secret keys to clients.
- Verify Stripe webhooks with the webhook signing secret.
