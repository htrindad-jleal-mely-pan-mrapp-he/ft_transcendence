# --- Angular App ---

FROM node:24-slim AS build
WORKDIR /app
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci
COPY frontend/ .
RUN npx ng build --configuration production

# --- nginx server ---

FROM nginx:stable
RUN apt update -y && apt upgrade -y && apt install -y --no-install-recommends openssl \
	&& rm -rf /var/lib/apt/lists/*
RUN mkdir -p /etc/nginx/ssl && openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
	-keyout		/etc/nginx/ssl/transcendence.key \
	-out		/etc/nginx/ssl/transcendence.crt \
	-subj		"/CN=localhost" \
	-addtext	"subjectAltName=DNS:localhost,IP:127.0.0.1"
COPY nginx/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist/frontend/browser /usr/share/nginx/html
