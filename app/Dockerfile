FROM nginxinc/nginx-unprivileged:stable-alpine

ENV APP_ENV=DEV

COPY index.html /opt/app/index.html.template
COPY --chown=101:101 index.html /usr/share/nginx/html/index.html
COPY --chmod=755 40-init-app.sh /docker-entrypoint.d/40-init-app.sh

EXPOSE 8080
