FROM node:22-bookworm-slim

WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       ca-certificates curl git xz-utils unzip ffmpeg \
    && rm -rf /var/lib/apt/lists/*

# Flutter 3.50.4 — installed directly from official Flutter SDK archive
RUN curl -fL \
    https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.4-stable.tar.xz \
    -o /tmp/flutter.tar.xz \
    && tar -xf /tmp/flutter.tar.xz -C /opt \
    && rm /tmp/flutter.tar.xz \
    && git config --global --add safe.directory /opt/flutter

ENV PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"

RUN flutter config --enable-web \
    && flutter --version

COPY flutter/pubspec.yaml ./
COPY flutter/pubspec.lock* ./
RUN flutter pub get

COPY flutter/ ./
RUN flutter build web --release -v

COPY render-service/package.json ./
RUN npm install --omit=dev

COPY render-service/ ./

ENV NODE_ENV=production
EXPOSE 8096

CMD ["node", "production-server.mjs"]
