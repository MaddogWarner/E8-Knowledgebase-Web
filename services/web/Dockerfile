FROM node:26-alpine AS builder

WORKDIR /app
COPY services/web/package*.json ./
RUN npm ci
COPY services/web/ ./
RUN npm run build

FROM nginx:alpine AS runtime

# Patch the base image before adding anything. Rebuilt without cache on every
# build (no-cache-filters in build-container.yml): a cached layer would replay
# the package set from whenever it was first built.
RUN apk upgrade --no-cache \
    && apk add --no-cache openssl
COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx/nginx.conf /etc/nginx/nginx.conf
COPY nginx/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 80 443
# The nginx master runs as root to bind 80/443 and write the self-signed cert into the
# mounted ./certs volume; worker processes drop to the `nginx` user. Moving to a
# non-root image needs a Docker-tested change to ports and cert ownership.
# nosemgrep: dockerfile.security.missing-user-entrypoint.missing-user-entrypoint
ENTRYPOINT ["/entrypoint.sh"]
