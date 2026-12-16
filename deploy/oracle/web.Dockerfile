FROM node:24-slim AS build
WORKDIR /app/frontend
COPY vercel.json /app/
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci
COPY frontend ./
ARG GIT_COMMIT_SHA=local
ENV GIT_COMMIT_SHA=${GIT_COMMIT_SHA}
RUN npm run build

FROM caddy:2
COPY deploy/oracle/Caddyfile /etc/caddy/Caddyfile
COPY --from=build /app/frontend/dist /srv
