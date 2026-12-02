#!/bin/sh
set -eu

CONF_FILE=${RPC_CONF_FILE:?RPC_CONF_FILE is required}
RPC_USER_FILE=${RPC_USER_FILE:-/run/secrets/rpc_user}
RPC_PASSWORD_FILE=${RPC_PASSWORD_FILE:-/run/secrets/rpc_password}
RPC_DAEMON=${RPC_DAEMON:?RPC_DAEMON is required}

if [ ! -r "$RPC_USER_FILE" ] || [ ! -r "$RPC_PASSWORD_FILE" ]; then
    echo "RPC credential secrets are required" >&2
    exit 1
fi
RPC_USER=$(cat "$RPC_USER_FILE")
RPC_PASSWORD=$(cat "$RPC_PASSWORD_FILE")
if [ -z "$RPC_USER" ] || [ -z "$RPC_PASSWORD" ]; then
    echo "RPC credential secrets must not be empty" >&2
    exit 1
fi
case "$RPC_USER$RPC_PASSWORD" in
    *[!A-Za-z0-9_-]*)
        echo "RPC credentials contain unsupported characters" >&2
        exit 1
        ;;
esac

umask 077
TEMP_CONF=$(mktemp "${CONF_FILE}.XXXXXX")
trap 'rm -f "$TEMP_CONF"' EXIT HUP INT TERM
if [ -f "$CONF_FILE" ]; then
    awk '!/^[[:space:]]*rpcuser[[:space:]]*=/ && !/^[[:space:]]*rpcpassword[[:space:]]*=/' "$CONF_FILE" > "$TEMP_CONF"
fi
printf '\nrpcuser=%s\nrpcpassword=%s\n' "$RPC_USER" "$RPC_PASSWORD" >> "$TEMP_CONF"
chmod 600 "$TEMP_CONF"
mv -f "$TEMP_CONF" "$CONF_FILE"
trap - EXIT HUP INT TERM

exec "$RPC_DAEMON" "$@"
