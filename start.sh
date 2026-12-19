#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "$0")" && pwd)"
SERVER="$ROOT/server"
MDB="$ROOT/runtime/mariadb"
DB="$ROOT/db"
JAVA="$ROOT/runtime/java/bin/java"
export LD_LIBRARY_PATH="$ROOT/runtime/compat/usr/lib:$MDB/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
mkdir -p "$ROOT/logs" "$DB/data"

if [[ ! -d "$DB/data/mysql" ]]; then
  echo 'Initializing the private MariaDB database...'
  "$MDB/scripts/mariadb-install-db" --no-defaults --basedir="$MDB" --datadir="$DB/data" --auth-root-authentication-method=normal --skip-test-db --user="$(id -un)" > "$ROOT/logs/db-init.log" 2>&1
fi

if [[ ! -f "$DB/mysql.pid" ]] || ! kill -0 "$(cat "$DB/mysql.pid" 2>/dev/null || true)" 2>/dev/null; then
  echo 'Starting the private database on 127.0.0.1:3307...'
  setsid "$MDB/bin/mariadbd" --no-defaults --basedir="$MDB" --datadir="$DB/data" --socket="$DB/mysql.sock" --pid-file="$DB/mysql.pid" --port=3307 --bind-address=127.0.0.1 --innodb-buffer-pool-size=256M --log-error="$ROOT/logs/mariadb.log" --user="$(id -un)" >/dev/null 2>&1 < /dev/null &
fi

READY=0
for _ in $(seq 1 60); do
  if "$MDB/bin/mariadb-admin" --no-defaults --protocol=tcp --host=127.0.0.1 --port=3307 -uroot ping >/dev/null 2>&1; then READY=1; break; fi
  sleep 1
done
if [[ "$READY" != 1 ]]; then echo 'Database did not start. See logs/mariadb.log'; exit 1; fi

if [[ ! -f "$DB/seed-imported" ]]; then
  echo 'Importing the bundled game database (first launch only)...'
  "$MDB/bin/mariadb" --no-defaults --protocol=tcp --host=127.0.0.1 --port=3307 -uroot -e 'CREATE DATABASE IF NOT EXISTS awnv3 CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;'
  "$MDB/bin/mariadb" --no-defaults --protocol=tcp --host=127.0.0.1 --port=3307 -uroot awnv3 < "$SERVER/seed.sql" 2> "$ROOT/logs/import.log" || { echo 'Database import failed. See logs/import.log'; exit 1; }
  touch "$DB/seed-imported"
fi

if [[ ! -f "$SERVER/out/.compiled" ]] || find "$SERVER/src" -name '*.java' -newer "$SERVER/out/.compiled" -print -quit | grep -q .; then
  echo 'Compiling the game server...'
  mkdir -p "$SERVER/out"
  (cd "$SERVER" && find src -name '*.java' -print > sources.txt)
  (cd "$SERVER" && "$ROOT/runtime/java/bin/javac" -encoding UTF-8 -cp 'lib/*' -processorpath 'lib/lombok-1.18.48.jar' -d out @sources.txt) || { echo 'Compile failed; see the messages above.'; exit 1; }
  touch "$SERVER/out/.compiled"
fi

if [[ -f "$ROOT/server.pid" ]] && kill -0 "$(cat "$ROOT/server.pid")" 2>/dev/null; then
  echo 'Game server is already running.'
  exit 0
fi
cd "$SERVER"
echo 'Starting the game server in the background; details are in logs/server.log.'
setsid "$JAVA" -Xms256m -Xmx3g -Xss256k -cp 'out:lib/*' -Duser.dir="$SERVER" -Duser.home="$ROOT/runtime/home" -Djava.util.prefs.userRoot="$ROOT/runtime/prefs" nro.server.ServerManager >> "$ROOT/logs/server.log" 2>&1 < /dev/null &
echo $! > "$ROOT/server.pid"
echo 'Server starting on Tailscale 100.80.44.27:14445.'
