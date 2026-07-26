# ── Build stage: compile Flutter web ─────────────────────────────────────────
FROM ghcr.io/cirruslabs/flutter:stable AS build

WORKDIR /app

# Cache deps first.
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

# Build the web bundle. The API/socket URLs are injected at build time so the
# same image points at your deployed Railway API.
#   Set these as Railway build args / variables (see DEPLOYMENT.md).
COPY . .
ARG API_BASE_URL=http://127.0.0.1:3000/api
ARG SOCKET_URL=http://127.0.0.1:3000
RUN flutter pub get \
 && flutter build web --release \
      --dart-define=API_BASE_URL=$API_BASE_URL \
      --dart-define=SOCKET_URL=$SOCKET_URL

# ── Runtime stage: serve the static build ────────────────────────────────────
FROM nginx:alpine AS runtime

# SPA routing + Railway's dynamic $PORT.
COPY nginx.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /app/build/web /usr/share/nginx/html

# Railway sets PORT; nginx template substitutes it at container start.
ENV PORT=8080
EXPOSE 8080

CMD ["nginx", "-g", "daemon off;"]
