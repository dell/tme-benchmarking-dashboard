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

#!/bin/bash
set -euo pipefail

read -p "Enter number of virtual users: " VU
export VU

# Validate integer input
if ! [[ "$VU" =~ ^[0-9]+$ ]]; then
    echo "Error: Please enter a valid integer."
    exit 1
fi

echo "HammerDB benchmark will now be ran against PostgreSQL database with $VU virtual user(s)"
read -n 1 -s -r -p "Press any key to continue..."
echo

echo 'Dropping the TPCC database from PostgreSQL to start fresh...'
docker exec -i postgres bash -lc '
  PGPASSWORD="$POSTGRES_PASSWORD" \
  psql -U "$POSTGRES_USER" -d postgres -c "DROP DATABASE TPCC WITH (FORCE)"
'

echo 'Initializing the TPCC database...'
# Execute TPCC database init script
docker exec -e VU="$VU" hammerdb sh -c '/home/hammerdb/hammerdbcli auto /usr/local/bin/db-init.tcl'

# Short pause
echo 'Sleeping for 5s'
sleep 5

echo 'Running HammerDB benchmark...'
# Stream the output, mirror to screen, and capture the *last* line that contains NOPM.
last_nopm=""
# Use process substitution to keep the while-loop in the current shell (so $last_nopm is retained)
while IFS= read -r line; do
    # Print every line as it arrives
    echo "$line"
    # Capture the last line that mentions NOPM
    if [[ "$line" == *NOPM* ]]; then
        last_nopm="$line"
    fi
done < <(
    # 2>&1 to capture both stdout/stderr
    docker exec -e VU="$VU" hammerdb sh -c 'export VU=$VU; /home/hammerdb/hammerdbcli auto /home/hammerdb/run-bench.tcl' 2>&1
)

echo
echo "Benchmark has finished, see above for output details"

# Print the captured NOPM line at the very end
# echo -e "\e[32m"
# if [[ -n "${last_nopm}" ]]; then
#     echo "=================================================="
#     echo "Final NOPM summary:"
#     echo "${last_nopm}"
#     echo "Benchmark was performed with ${VU} virtual users"
#     echo "=================================================="
# else
#     echo "NOTE: No 'NOPM' was found in the benchmark output."
#     echo "The test run has failed."
#     echo "Please check your system and try again."
# fi
# Path to the cumulative results file
RESULTS_FILE="run-output.txt"
last_nopm=${last_nopm//$'\r'/}

# Timestamp prefix for each line in the result
prefix="[$(date +'%Y-%m-%d %H:%M:%S %Z')] "

# 1) Show previous run results (if any)
if [[ -s "$RESULTS_FILE" ]]; then
    echo "==================== Previous Run Results ===================="
    cat "$RESULTS_FILE"
    echo "=============================================================="
else
    echo "No previous results found in '$RESULTS_FILE'."
fi

# 2) Build the current run output block (each line prefixed with timestamp)
current_block=""
if [[ -n "${last_nopm}" ]]; then
    current_block+="${prefix}==================================================\n"
    current_block+="${prefix}Final NOPM summary:\n"
    # # Prefix each line of last_nopm in case it is multiline
    # while IFS= read -r line; do
    #     current_block+="${prefix}${line}\n"
    # done <<< "${last_nopm}"
    current_block+="${prefix}${last_nopm}\n"
    current_block+="${prefix}Benchmark was performed with ${VU} virtual users\n"
    current_block+="${prefix}==================================================\n"
else
    current_block+="${prefix}NOTE: No 'NOPM' was found in the benchmark output.\n"
    current_block+="${prefix}The test run has failed.\n"
    current_block+="${prefix}Please check your system and try again.\n"
fi

# 3) Output current run results to console
printf "%b" "$current_block"

# 4) Append current run results to the results file with a timestamped header
run_header="-------------------- Run @ $(date +'%Y-%m-%d %H:%M:%S %Z') --------------------"
{
    echo "$run_header"
    printf "%b" "$current_block"
} >> "$RESULTS_FILE"
echo -e "\e[0m"
