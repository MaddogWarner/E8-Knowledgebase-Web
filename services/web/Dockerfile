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
ENTRYPOINT ["/entrypoint.sh"]
