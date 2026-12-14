#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "$0")" && pwd)"
MDB="$ROOT/runtime/mariadb"
export LD_LIBRARY_PATH="$ROOT/runtime/compat/usr/lib:$MDB/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
if [[ -S "$ROOT/db/mysql.sock" ]]; then
  "$MDB/bin/mariadb-admin" --no-defaults --socket="$ROOT/db/mysql.sock" -uroot shutdown
  echo 'Private database stopped.'
else
  echo 'Private database is not running.'
fi
