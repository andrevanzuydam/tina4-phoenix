#!/usr/bin/env bash
# Released Firebird versions as servers, for any client on this Mac (isql, fbparam, Python).
#
#   phoenix/qa/old-server.sh start <tag> [port]   e.g. start 3 33003; prints the connection prefix
#   phoenix/qa/old-server.sh stop  <tag>
#   phoenix/qa/old-server.sh stop-all
#
# Official images (hub.docker.com/r/firebirdsql/firebird): 5.x native arm64, 3.x/4.x under
# amd64 emulation. SYSDBA/masterkey (local test credentials). Databases live inside the
# container under /var/lib/firebird/data and go with it on stop.
set -euo pipefail
NAME() { echo "fb-old-${1//./-}"; }
case "${1:-}" in
  start)
    T="${2:?tag}"; P="${3:-$((33000 + RANDOM % 900))}"
    case "$T" in 5*|latest) PLAT=() ;; *) PLAT=(--platform linux/amd64) ;; esac
    docker rm -f "$(NAME "$T")" >/dev/null 2>&1 || true
    docker run -d --name "$(NAME "$T")" ${PLAT[@]+"${PLAT[@]}"} -p "$P:3050" \
      -e FIREBIRD_ROOT_PASSWORD=masterkey -e FIREBIRD_CONF_WireCrypt=Enabled \
      "firebirdsql/firebird:$T" >/dev/null
    for _ in $(seq 1 60); do
      (echo > "/dev/tcp/127.0.0.1/$P") 2>/dev/null && break; sleep 1
    done
    sleep 2
    echo "localhost/$P:/var/lib/firebird/data/"
    ;;
  stop) docker rm -f "$(NAME "${2:?tag}")" >/dev/null 2>&1 || true; echo stopped ;;
  stop-all) docker ps -a --format '{{.Names}}' | grep '^fb-old-' | xargs -r docker rm -f >/dev/null; echo stopped ;;
  *) sed -n '2,11p' "$0"; exit 2 ;;
esac
