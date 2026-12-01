# Static Next.js export runtime. The Jenkins pipeline builds app/out before this image.
FROM nginxinc/nginx-unprivileged:stable-alpine

LABEL org.opencontainers.image.title="HYBRIDOPS Portfolio" \
      org.opencontainers.image.description="Static portfolio packaged by the HYBRIDOPS CI pipeline" \
      org.opencontainers.image.vendor="HYBRIDOPS"

COPY --chown=101:101 docker/nginx.conf /etc/nginx/conf.d/default.conf
COPY --chown=101:101 out/ /usr/share/nginx/html/

USER 101:101
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1:8080/healthz || exit 1
