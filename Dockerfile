# Production Node.js + Express + SQLite + Flutter Web server
FROM node:22-slim
RUN apt-get update && apt-get install -y python3 make g++ && rm -rf /var/lib/apt/lists/*
WORKDIR /app/backend

COPY backend/package*.json ./
RUN npm ci --omit=dev || npm install --omit=dev

COPY backend/src ./src
COPY backend/scripts ./scripts
COPY build/web ./public

RUN mkdir -p /data
ENV PORT=3000
ENV HOST=0.0.0.0
ENV DB_PATH=/data/drugsense_ai.sqlite
ENV STATIC_WEB_DIR=/app/backend/public
ENV CORS_ORIGIN=*

EXPOSE 3000
CMD ["node", "src/server.js"]
