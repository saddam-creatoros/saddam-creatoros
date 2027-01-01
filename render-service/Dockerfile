FROM node:22-bookworm-slim

WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends ffmpeg ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY render-service/package.json ./
RUN npm install --omit=dev

COPY render-service/ ./
COPY web/ ./web/

ENV NODE_ENV=production
ENV PRODUCTION_PORT=8096

EXPOSE 8096

CMD ["node", "production-server.mjs"]
