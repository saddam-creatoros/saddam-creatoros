# CreatorOS V63 — Deployment & Real Cloud Connection

V63 turns the V62 infrastructure into a repeatable deployment bundle.

## Local production-like stack

1. Install Docker + Docker Compose.
2. Copy `render-service/.env.v63.docker.example` to `render-service/.env.v63.docker`.
3. Set `CREATOROS_JWT_SECRET` to a long random value.
4. Run:

```bash
docker compose -f docker-compose.v63.yml up --build
```

5. Check `http://localhost:8096/health` and `/ready`.
6. PostgreSQL is on 5432; MinIO API is on 9000 and console on 9001.

The compose stack automatically runs the V63 SQL migration and creates the private `creatoros` bucket.

## Real cloud deployment

Use a managed PostgreSQL database and an S3-compatible bucket (AWS S3, Cloudflare R2, Backblaze B2 S3 API, etc.). Set the production environment variables in `.env.production.example`.

Important values:
- `DATABASE_URL`
- `CREATOROS_JWT_SECRET`
- `S3_ENDPOINT`, `S3_REGION`, `S3_BUCKET`
- `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY`
- `CORS_ORIGIN`
- `STRIPE_SECRET_KEY`, `STRIPE_PRO_PRICE_ID`, `STRIPE_WEBHOOK_SECRET`
- `BILLING_SUCCESS_URL`, `BILLING_CANCEL_URL`

Build the API from `render-service/Dockerfile` and expose port 8096 behind HTTPS.

## Flutter connection

Use `CreatorOSProductionApiV63` and set `baseUrl` to the HTTPS API domain, for example:

`https://api.creatoros.example`

The V63 client now performs the full upload sequence:

Flutter bytes → API presign → direct S3/MinIO PUT → API completion/verification → ready asset.

## Production checklist

- [ ] Managed PostgreSQL configured
- [ ] Private object-storage bucket configured
- [ ] HTTPS/TLS enabled
- [ ] CORS restricted to the real app domains
- [ ] Stripe product/price created
- [ ] Stripe webhook configured for `/billing/webhook`
- [ ] Secrets stored in platform secret manager
- [ ] Database backups enabled
- [ ] API health/ready checks configured
- [ ] Flutter production API URL set
- [ ] Test register/login/upload/download/project save/payment

V63 is deployment-ready infrastructure, but real cloud accounts and credentials must still be supplied before public launch.
