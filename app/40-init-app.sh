#!/bin/sh
set -eu

export APP_ENV="${APP_ENV:-DEV}"

case "$APP_ENV" in
    DEV)  ENV_COLOR="#22c55e" ;;
    PROD) ENV_COLOR="#ef4444" ;;
    *)    ENV_COLOR="#9ca3af" ;;
esac

export ENV_COLOR

envsubst '${APP_ENV} ${ENV_COLOR}' \
    < /opt/app/index.html.template \
    > /usr/share/nginx/html/index.html
