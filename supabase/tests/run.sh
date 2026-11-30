#!/usr/bin/env bash
# Roda os testes SQL num Postgres temporario que simula o auth do Supabase.
set -uo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUPA="$(cd "$DIR/.." && pwd)"
PORT=54329
SOCK=/tmp

# Localiza binarios do Postgres (PG_BIN tem prioridade; senao a maior versao).
if [ -z "${PG_BIN:-}" ]; then
  PG_BIN="$(ls -d /usr/lib/postgresql/*/bin 2>/dev/null | sort -V | tail -n1)"
fi
if [ -z "${PG_BIN:-}" ] || [ ! -x "$PG_BIN/initdb" ]; then
  echo "initdb nao encontrado; defina PG_BIN" >&2
  exit 2
fi

# Como root, initdb/pg_ctl recusam rodar: usa usuario sem privilegio.
RUN=""
DATA="$(mktemp -d /tmp/caneta-pg.XXXXXX)"
if [ "$(id -u)" -eq 0 ]; then
  chown nobody "$DATA"
  RUN="su nobody -s /bin/bash -c"
fi
as_pg() { if [ -n "$RUN" ]; then $RUN "$1"; else bash -c "$1"; fi; }

STARTED=0
cleanup() {
  if [ "$STARTED" -eq 1 ]; then
    as_pg "'$PG_BIN/pg_ctl' -D '$DATA/d' -m immediate stop" >/dev/null 2>&1
  fi
  rm -rf "$DATA"
}
trap cleanup EXIT

as_pg "'$PG_BIN/initdb' -D '$DATA/d' -U postgres -A trust --no-sync -E UTF8 --locale=C" >/dev/null \
  || { echo "initdb falhou" >&2; exit 2; }
as_pg "'$PG_BIN/pg_ctl' -D '$DATA/d' -w -l '$DATA/log' -o \"-k $SOCK -p $PORT -c listen_addresses='' -c fsync=off\" start" >/dev/null \
  || { echo "pg_ctl start falhou" >&2; cat "$DATA/log" >&2; exit 2; }
STARTED=1

psqlc() {
  PGOPTIONS='-c client_min_messages=warning' psql -X -q -h "$SOCK" -p "$PORT" -U postgres \
    -v ON_ERROR_STOP=1 "$@"
}

psqlc -d postgres -c "create database teste" || exit 2

apply() {
  if ! psqlc -d teste -f "$1" >/dev/null; then
    echo "FAIL $(basename "$1")" >&2
    exit 1
  fi
}

apply "$DIR/harness/supabase_stub.sql"
apply "$DIR/harness/helpers.sql"
for f in $(ls "$SUPA"/migrations/*.sql 2>/dev/null | sort); do apply "$f"; done

for f in $(ls "$DIR"/[0-9]*.sql 2>/dev/null | sort); do
  if psqlc -d teste -f "$f" >/dev/null; then
    echo "OK $(basename "$f")"
  else
    echo "FAIL $(basename "$f")" >&2
    exit 1
  fi
done
