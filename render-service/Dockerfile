FROM ghcr.io/cirruslabs/flutter:stable AS flutter-build

WORKDIR /app/flutter

COPY flutter/pubspec.yaml flutter/pubspec.lock* ./
RUN flutter pub get

COPY flutter/ ./
RUN flutter config --enable-web
RUN flutter build web --release

FROM node:20-alpine

WORKDIR /app

COPY render-service/package*.json ./
RUN npm install --omit=dev

COPY render-service/ ./
COPY --from=flutter-build /app/flutter/build/web ./web

ENV NODE_ENV=production

EXPOSE 8096

CMD ["node", "production-server.mjs"]
