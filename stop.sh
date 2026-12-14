#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "$0")" && pwd)"
MDB="$ROOT/runtime/mariadb"
export LD_LIBRARY_PATH="$ROOT/runtime/compat/usr/lib:$MDB/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
if [[ -f "$ROOT/server.pid" ]]; then
  PID="$(cat "$ROOT/server.pid")"
  if [[ "$PID" =~ ^[0-9]+$ ]] && kill -0 "$PID" 2>/dev/null; then
    echo 'Stopping the game server...'
    kill -INT "$PID" 2>/dev/null || true
    for _ in $(seq 1 20); do
      kill -0 "$PID" 2>/dev/null || break
      sleep 1
    done
    if kill -0 "$PID" 2>/dev/null; then kill -TERM "$PID" 2>/dev/null || true; fi
  fi
fi
if [[ -S "$ROOT/db/mysql.sock" ]]; then
  "$MDB/bin/mariadb-admin" --no-defaults --socket="$ROOT/db/mysql.sock" -uroot shutdown || true
fi
echo 'Local game server and database stopped.'
