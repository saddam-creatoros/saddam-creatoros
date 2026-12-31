# =========================
# STAGE 1 — Flutter Web Build
# =========================
FROM ghcr.io/cirruslabs/flutter:stable AS flutter-build

WORKDIR /app/flutter

COPY flutter/pubspec.yaml flutter/pubspec.lock* ./
RUN flutter pub get

COPY flutter/ ./

RUN flutter config --enable-web
RUN flutter build web --release

# =========================
# STAGE 2 — CreatorOS API
# =========================
FROM node:22-bookworm-slim

WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends ffmpeg \
    && rm -rf /var/lib/apt/lists/*

COPY render-service/package.json ./
RUN npm install --omit=dev

COPY render-service/ ./

# Flutter Web production files
COPY --from=flutter-build /app/flutter/build/web ./web

ENV NODE_ENV=production

EXPOSE 8096

CMD ["node", "production-server.mjs"]
