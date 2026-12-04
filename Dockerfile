# Image for a Laravel for Go application on Railway.
#
#   assets   Node installs the frontend dependencies and builds them into public/build
#   build    Go compiles the application into one static binary
#   runtime  Alpine with the binary, public/, storage/, and entrypoint.sh
#
# Base images are pinned by digest. Each digest is the multi-architecture index
# of the tag named beside it, as published on Docker Hub on 2026-12-04.
#
#   node:22-alpine3.24         sha256:1314fb30ec37592d5845e5a160d522c0e680972aa534549940b8d73bde88481a
#   golang:1.27.4-alpine3.24   sha256:70bd7ddea8b6cbe5d6943cde279d6b67feb10cc924fb9100d1d8757c1575b280
#   alpine:3.24.4              sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf

# ---- Stage 1: frontend assets ------------------------------------------------
FROM node:22-alpine3.24@sha256:1314fb30ec37592d5845e5a160d522c0e680972aa534549940b8d73bde88481a AS assets

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci --audit false

COPY vite.config.ts tsconfig.json ./
COPY resources ./resources
COPY public ./public
RUN npm run build

# ---- Stage 2: Go binary ------------------------------------------------------
FROM golang:1.27.4-alpine3.24@sha256:70bd7ddea8b6cbe5d6943cde279d6b67feb10cc924fb9100d1d8757c1575b280 AS build

WORKDIR /app

COPY go.mod go.sum ./
RUN go mod download

COPY . .
COPY --from=assets /app/public/build ./public/build

RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/app .

# ---- Stage 3: runtime --------------------------------------------------------
FROM alpine:3.24.4@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf

# ca-certificates for outbound TLS, tzdata for time zones, su-exec so the
# entrypoint can hand a mounted volume to the app user and continue as that user.
RUN apk add --no-cache ca-certificates tzdata su-exec \
    && adduser -D -u 10001 -h /app app

WORKDIR /app

COPY --from=build /out/app ./app
COPY --chmod=755 entrypoint.sh ./entrypoint.sh
COPY --from=build --chown=app:app /app/public ./public
COPY --from=build --chown=app:app /app/storage ./storage

# Settings that are the same in every deployment are baked in. Everything that
# differs per deployment (APP_KEY, APP_URL, DATABASE_URL) comes from Railway.
ENV APP_ENV=production \
    APP_DEBUG=false \
    SERVER_HOST=0.0.0.0 \
    SESSION_DRIVER=database \
    CACHE_STORE=database \
    QUEUE_CONNECTION=database \
    STARTER_DEMO=true

# The container starts as root only so entrypoint.sh can prepare a mounted
# volume. The application itself always runs as the app user.
CMD ["/app/entrypoint.sh", "web"]
