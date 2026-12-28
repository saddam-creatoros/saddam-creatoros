# CreatorOS V64 — Public Deployment Pack

V64 packages CreatorOS for a real managed deployment. The repository can be connected to Render for the API + PostgreSQL, while object storage can be Cloudflare R2/AWS S3 and billing Stripe.

## What is real now
- Docker API image
- PostgreSQL schema/migrations
- S3-compatible presigned PUT uploads
- upload completion verification
- signed downloads
- Stripe subscription checkout + webhook
- `/health` and `/ready`
- Render deployment blueprint (`render.yaml`)
- production environment contract

## Required external accounts
1. Render — API + PostgreSQL
2. Cloudflare R2 or AWS S3 — private media storage
3. Stripe — CreatorOS Pro subscription
4. GitHub — source repository

Real credentials cannot be created from this environment. They must be supplied by the owner in the deployment platform's secret manager.

## Render deployment
1. Push this project to a private GitHub repository.
2. In Render, create a Blueprint and select the repository.
3. Render reads `render.yaml` and creates the API + PostgreSQL.
4. Set the `sync: false` secrets in the Render dashboard.
5. Deploy and confirm `https://<service>.onrender.com/health` returns `ok:true`.
6. Confirm `/ready` returns `ready:true`.

## Cloudflare R2 / S3
Create a private bucket and an application key with only the permissions needed for CreatorOS.
Set:
- `S3_ENDPOINT`
- `S3_REGION=auto` for R2
- `S3_BUCKET`
- `S3_ACCESS_KEY_ID`
- `S3_SECRET_ACCESS_KEY`

Never put these credentials in Flutter.

## Stripe
Create a recurring CreatorOS Pro Price and set:
- `STRIPE_SECRET_KEY`
- `STRIPE_PRO_PRICE_ID`
- `STRIPE_WEBHOOK_SECRET`
- `BILLING_SUCCESS_URL`
- `BILLING_CANCEL_URL`

Configure webhook endpoint:
`https://<api-domain>/billing/webhook`

Subscribe at minimum to:
- checkout.session.completed
- customer.subscription.created
- customer.subscription.updated
- customer.subscription.deleted
- invoice.paid
- invoice.payment_failed

## Flutter
Set the production API base URL to the deployed HTTPS API. Do not ship local URLs such as `localhost:8096` in the production build.

The upload sequence is:
1. authenticate
2. request presigned PUT URL
3. upload directly to object storage
4. call completion endpoint
5. obtain signed download URL

## Go-live test
- register account
- login
- create project
- upload an image/video/audio asset
- verify asset becomes `ready`
- download using signed URL
- save/reload project
- open Stripe Checkout
- complete test subscription
- confirm webhook changes plan to `pro`
- verify `/ready`

## Important
This package is deployment-ready, but it is not honestly possible to claim public deployment until real Render/R2/S3/Stripe accounts and secrets are configured.
