FROM nginx:stable
RUN apt-get update -y && apt-get install -y --no-install-recommends openssl \
	&& rm -rf /var/lib/apt/lists/*
RUN mkdir -p /etc/nginx/ssl && openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
	-keyout		/etc/nginx/ssl/transcendence.key \
	-out		/etc/nginx/ssl/transcendence.crt \
	-subj		"/CN=localhost" \
	-addext		"subjectAltName=DNS:localhost,IP:127.0.0.1"
COPY deploy/nginx /etc/nginx/conf.d/default.conf
