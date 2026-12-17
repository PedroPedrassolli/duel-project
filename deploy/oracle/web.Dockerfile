FROM node:24-slim AS build
WORKDIR /app/frontend
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci
COPY frontend ./
ARG GIT_COMMIT_SHA=local
ENV GIT_COMMIT_SHA=${GIT_COMMIT_SHA}
RUN npm run build
RUN apt-get update && apt-get install -y --no-install-recommends brotli && rm -rf /var/lib/apt/lists/* \
  && find dist -type f -regex '.*\.\(html\|js\|css\|svg\|txt\|json\|xml\|webmanifest\)' \
    -exec brotli --keep --best {} + -exec gzip --keep --best {} +

FROM caddy:2
COPY deploy/oracle/Caddyfile /etc/caddy/Caddyfile
COPY --from=build /app/frontend/dist /srv
