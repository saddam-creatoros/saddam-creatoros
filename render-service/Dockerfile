FROM node:22-bookworm-slim

WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       ca-certificates \
       curl \
       git \
       xz-utils \
       unzip \
       ffmpeg \
    && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 --branch 3.50.4 https://github.com/flutter/flutter.git /opt/flutter

ENV PATH="/usr/local/bin:/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"

RUN printf '#!/bin/sh\nexec /usr/bin/tar --no-same-owner "$@"\n' > /usr/local/bin/tar \
    && chmod +x /usr/local/bin/tar

RUN flutter config --enable-web \
    && flutter --version

COPY flutter/pubspec.yaml ./flutter/

WORKDIR /app/flutter

RUN flutter pub get

COPY flutter/ ./

# Generate the missing Flutter Web platform files without replacing the app source.
RUN flutter create --platforms web /tmp/creatoros_web_template \
    && rm -rf web \
    && cp -a /tmp/creatoros_web_template/web ./web \
    && rm -rf /tmp/creatoros_web_template

RUN flutter build web --release

WORKDIR /app

COPY render-service/package.json ./

RUN npm install --omit=dev

COPY render-service/ ./

ENV NODE_ENV=production

EXPOSE 8096

CMD ["node", "production-server.mjs"]
