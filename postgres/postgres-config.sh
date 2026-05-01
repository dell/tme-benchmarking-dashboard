#
# Copyright (c) 2025-2026, Dell Inc. All rights reserved.
# Redistribution and use in source and binary forms, with or without modification, 
# are permitted provided that the following conditions are met:
#    * Redistributions of source code must retain the above copyright
#      notice, this list of conditions and the following disclaimer.
#    * Redistributions in binary form must reproduce the above copyright
#      notice, this list of conditions and the following disclaimer in the
#      documentation and/or other materials provided with the distribution.
#    * Neither the name of the Dell, Inc. nor the
#      names of its contributors may be used to endorse or promote products
#      derived from this software without specific prior written permission.
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" 
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE 
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE 
# ARE DISCLAIMED. IN NO EVENT SHALL Dell, Inc. BE LIABLE FOR ANY DIRECT, 
# INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES 
# (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR 
# SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) 
# HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, 
# STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN 
# ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE 
# POSSIBILITY OF SUCH DAMAGE.
#

#!/usr/bin/env bash
set -euo pipefail

# --- config paths (single source of truth) ---------------------------------
PG_CONF="./postgres/postgresql.conf"
PG_HBA="./postgres/pg_hba.conf"

# --- user-configurable values ----------------------------------------------
POSTGRES_PORT="${POSTGRES_PORT:-5432}"   # override like: POSTGRES_PORT=5433 ./script.sh
MAX_CONNECTIONS="${MAX_CONNECTIONS:-1000}"

# --- helpers ----------------------------------------------------------------

# set_pg_param KEY VALUE FILE
# - If KEY exists (even commented), replace the *first* occurrence with "KEY = VALUE"
# - Otherwise append "KEY = VALUE" at the end
set_pg_param() {
  local key="$1"
  local value="$2"
  local file="$3"

  # Match lines like:
  #   key = ...
  #   #key = ...
  #   # key = ...
  if grep -Eq "^[[:space:]]*#?[[:space:]]*${key}[[:space:]]*=" "$file"; then
    # Replace first match only (multi-line safe)
    perl -0777 -i -pe "s/^[[:space:]]*#?[[:space:]]*${key}[[:space:]]*=.*\$/${key} = ${value}/m" "$file"
  else
    printf '\n%s = %s\n' "$key" "$value" >> "$file"
  fi
}

# ensure_hba_line "exact line" FILE
# Adds the line only if it isn't present already (ignores whitespace differences).
ensure_hba_line() {
  local line="$1"
  local file="$2"

  # Turn runs of whitespace into a whitespace-regex so formatting differences won't duplicate.
  local pattern
  pattern="$(printf '%s' "$line" | sed -E 's/[[:space:]]+/[[:space:]]+/g')"

  if ! grep -Eq "^[[:space:]]*${pattern}[[:space:]]*$" "$file"; then
    printf '\n%s\n' "$line" >> "$file"
  fi
}

# ensure_file exists
ensure_file() {
  local f="$1"
  if [[ ! -f "$f" ]]; then
    echo "ERROR: file not found: $f" >&2
    exit 1
  fi
}

# --- sanity checks ----------------------------------------------------------
ensure_file "$PG_CONF"
ensure_file "$PG_HBA"

# --- listen / port / pg_hba -------------------------------------------------
echo "Configuring listen_addresses + port + pg_hba (idempotent)..."
set_pg_param "listen_addresses" "'*'" "$PG_CONF"
set_pg_param "port" "${POSTGRES_PORT}" "$PG_CONF"
ensure_hba_line "host all all 0.0.0.0/0 md5" "$PG_HBA"

# Optional IPv6 access (uncomment if needed)
# ensure_hba_line "host all all ::0/0 md5" "$PG_HBA"

# --- compute memory-based settings -----------------------------------------
TOTAL_MEM_KB=$(awk '/MemTotal/ {print $2}' /proc/meminfo)
TOTAL_MEM_MB=$((TOTAL_MEM_KB / 1024))
SHARED_BUFFERS_MB=$((TOTAL_MEM_MB / 4))     # 25%

echo "Configuring shared_buffers to ${SHARED_BUFFERS_MB}MB (25% of RAM)..."
set_pg_param "shared_buffers" "${SHARED_BUFFERS_MB}MB" "$PG_CONF"

echo "Configuring max_connections to ${MAX_CONNECTIONS}..."
set_pg_param "max_connections" "${MAX_CONNECTIONS}" "$PG_CONF"

# work_mem = shared_buffers / max_connections
WORK_MEM_MB=$((SHARED_BUFFERS_MB / MAX_CONNECTIONS))
# Prevent invalid 0MB
if (( WORK_MEM_MB < 1 )); then WORK_MEM_MB=1; fi

echo "Configuring work_mem to ${WORK_MEM_MB}MB (shared_buffers / max_connections)..."
set_pg_param "work_mem" "${WORK_MEM_MB}MB" "$PG_CONF"

MAINTENANCE_WORK_MEM_MB=$((TOTAL_MEM_MB / 8))  # 12.5%
echo "Configuring maintenance_work_mem to ${MAINTENANCE_WORK_MEM_MB}MB (12.5% of RAM)..."
set_pg_param "maintenance_work_mem" "${MAINTENANCE_WORK_MEM_MB}MB" "$PG_CONF"

CPU_CORES=$(nproc)
MAX_WORKER_PROCESSES=$((CPU_CORES * 4))
echo "Configuring max_worker_processes to ${MAX_WORKER_PROCESSES} (cores * 4)..."
set_pg_param "max_worker_processes" "${MAX_WORKER_PROCESSES}" "$PG_CONF"

echo "Configuring wal_buffers to -1 (auto)..."
set_pg_param "wal_buffers" "-1" "$PG_CONF"

echo "Configuring autovacuum_work_mem to -1 (auto)..."
set_pg_param "autovacuum_work_mem" "-1" "$PG_CONF"

EFFECTIVE_CACHE_SIZE_MB=$((TOTAL_MEM_MB / 2))  # 50%
echo "Configuring effective_cache_size to ${EFFECTIVE_CACHE_SIZE_MB}MB (50% of RAM)..."
set_pg_param "effective_cache_size" "${EFFECTIVE_CACHE_SIZE_MB}MB" "$PG_CONF"

# --- additional fixed settings (also idempotent) ----------------------------
echo "Applying additional settings (idempotent)..."
set_pg_param "max_locks_per_transaction" "64" "$PG_CONF"
set_pg_param "max_wal_size" "${SHARED_BUFFERS_MB}" "$PG_CONF"
set_pg_param "checkpoint_completion_target" "0.9" "$PG_CONF"
set_pg_param "checkpoint_warning" "1" "$PG_CONF"
set_pg_param "autovacuum_freeze_max_age" "1000000000" "$PG_CONF"
set_pg_param "vacuum_freeze_min_age" "10000000" "$PG_CONF"
set_pg_param "autovacuum_vacuum_cost_limit" "3000" "$PG_CONF"
set_pg_param "max_files_per_process" "5000" "$PG_CONF"
set_pg_param "wal_compression" "on" "$PG_CONF"
set_pg_param "log_checkpoints" "on" "$PG_CONF"

echo "Done. Re-running this script will not create duplicates."
