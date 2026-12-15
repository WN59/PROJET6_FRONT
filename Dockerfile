# syntax=docker/dockerfile:1

# ---- Build stage: compile the Angular application ----
# Node 24 LTS: latest Node major officially supported by Angular 20.
FROM node:24.24-alpine AS build
WORKDIR /app

# Copy the manifests first: the dependency layer is rebuilt only when they change.
COPY package.json package-lock.json ./
RUN --mount=type=cache,target=/root/.npm \
    npm ci --no-audit --no-fund

COPY . .
RUN npm run build

# ---- Runtime stage: serve the static files with Nginx ----
FROM nginx:1.30-alpine AS runtime

COPY nginx/nginx.conf /etc/nginx/nginx.conf
# Angular's application builder writes the static site to dist/<project>/browser.
COPY --from=build /app/dist/olympic-games-starter/browser /app

# nginx.conf keeps its pid and temp files in /tmp, so the server can run without root.
USER nginx
EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -q --spider http://127.0.0.1/ || exit 1
