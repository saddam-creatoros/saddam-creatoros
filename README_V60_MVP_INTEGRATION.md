# CreatorOS V60 — MVP Integration

V60 converts the V59 gap-closing foundation into an owned-project MVP integration layer.

## Added
- JWT-style signed session tokens with 7-day expiry.
- Project CRUD owned by authenticated users.
- Optimistic project versioning via `If-Match`.
- Project conflict response with server copy.
- AI jobs can reference an owned asset by `assetId` instead of exposing server paths to the client.
- Flutter `MvpApiV60` for project lifecycle and AI job creation.

## Core flow
Auth → Projects → Asset ownership → AI Job → Render → Save/Export

## Still required before public launch
- Real database (PostgreSQL/Supabase/Firebase).
- Object storage (S3/R2/Supabase Storage).
- Real payment provider and webhook verification.
- Production JWT/refresh-token implementation or managed auth.
- Rate limiting, audit logs, malware/file validation, HTTPS, secrets management.
- Flutter compile + device QA on Android/iOS/desktop/web.
