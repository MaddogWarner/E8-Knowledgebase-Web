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
# Run as the image's unprivileged `nginx` user (UID/GID 101). It needs to write
# nginx's temp paths, the TLS link directory and, when nothing is mounted, the
# self-signed certificate directory. The pid file lives in /tmp (nginx.conf).
RUN chmod 755 /entrypoint.sh \
    && mkdir -p /etc/nginx/certs /etc/nginx/tls \
    && chown -R 101:101 /var/cache/nginx /etc/nginx/certs /etc/nginx/tls \
    && chmod 700 /etc/nginx/tls

EXPOSE 80 443
# Ports 80/443 bind without root because Docker sets
# net.ipv4.ip_unprivileged_port_start=0 in each container's network namespace.
USER 101:101
ENTRYPOINT ["/entrypoint.sh"]
