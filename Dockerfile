# Immich server, the official image pinned to a release. The wrapper creates the first
# administrator from Railway variables before the public port opens (a fresh Immich makes
# whoever signs up first its admin), turns the setup endpoints off for good, and shows a
# page that says what to fix instead of a crash loop.
FROM ghcr.io/immich-app/immich-server:v3.4.2

COPY --chmod=0755 railway-entrypoint.sh /usr/src/app/server/bin/railway-entrypoint.sh
COPY railway-notice.js /usr/src/app/railway-notice.js

# Railway's edge and healthcheck come from 100.64.0.0/10: trust it so logs and rate
# limits see the real client address.
ENV IMMICH_TRUSTED_PROXIES=100.64.0.0/10 \
	IMMICH_LOG_FORMAT=console \
	NO_COLOR=true

CMD ["railway-entrypoint.sh"]
