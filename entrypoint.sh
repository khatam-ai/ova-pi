#!/bin/sh
set -eu

dir=${PI_DIR:-/var/lib/pi}
listen=${PI_LISTEN:-0.0.0.0}
port=${PI_PORT:-8799}

set -- server --dir "$dir" --host "$listen" --port "$port"
if [ -n "${PI_PUBLIC_HOST:-}" ]; then
  set -- "$@" --public-host "$PI_PUBLIC_HOST"
fi

exec pi-roam "$@"
