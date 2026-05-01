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
SECONDS=0
echo -e "\e[32m"
echo "This will deploy Telegraf-InfluxDB-Gafana + Postgres-HammerDB Benchmarking stack"
echo ""
echo "Press any key to continue..."
read -n 1 -s
echo "Continuing..."
echo ""
# Prompt for iDRAC credentials
echo "---NOTE: iDRAC IP will be retrieved automatically---"
read -r -p "Enter this server's iDRAC username: " IDRAC_USER
read -r -s -p "Enter iDRAC password: " IDRAC_PASSWORD
sed -i "s/^IDRAC_USER=.*/IDRAC_USER=$IDRAC_USER/" .env
sed -i "s/^IDRAC_PASSWORD=.*/IDRAC_PASSWORD=$IDRAC_PASSWORD/" .env

echo ""

echo "Removing old token from .env file..."
sed -i 's/^INFLUXDB_TOKEN=.*/INFLUXDB_TOKEN=/' .env
echo ""

echo -e "\e[32m"
echo "Checking if Docker is installed..."
if command -v docker >/dev/null 2>&1 \
   && docker info >/dev/null 2>&1; then
  echo "[INFO] Docker is already installed and engine is reachable."
else
    echo "[INFO] Installing Docker on Ubuntu..."
    wget https://get.docker.com -O install.sh
    chmod 755 install.sh
    ./install.sh
fi
echo "Verifying installation..."
docker --version
echo ""

echo ""
echo -e "\e[32m"
echo "Installing ipmitool and extracting iDRAC URL into .env file..."
apt install ipmitool -y
VAL="$(ipmitool mc getsysinfo delloem_url 2>/dev/null | tr -d '\r')"
if [ -z "$VAL" ]; then
  echo "ERROR: Couldn't retrieve iDRAC URL. Please check and make sure it's online." >&2
  exit 1
fi
ESCAPED_VAL="$(printf '%s' "$VAL" | sed 's/[&/\]/\\&/g')"
# Replace if present; otherwise append
if grep -qE '^IDRAC_URL=' .env; then
  sed -i.bak -E "s|^IDRAC_URL=.*$|IDRAC_URL=${ESCAPED_VAL}|" .env
else
  cp -p .env .env.bak
  printf '\nIDRAC_URL=%s\n' "$VAL" >> .env
fi

echo "SUCCESS: IDRAC_URL set to: $VAL"
echo ""

echo ""
echo -e "\e[32m"
echo "Bringing up InfluxDB container..."
docker compose up -d influxdb3-core
echo ""

echo -e "\e[32m"
echo "Generating an admin token in the InfluxDB container and adding it into the .env file..."
docker compose exec influxdb3-core influxdb3 create token --admin > token.txt
grep -Po 'Bearer\s*\K[^ ]+' token.txt > puretoken.txt
export TOKEN=$(<puretoken.txt)
sed -i "s/^INFLUXDB_TOKEN=.*/INFLUXDB_TOKEN=$TOKEN/" .env
rm token.txt puretoken.txt
echo "Done!"

echo ""
echo -e "\e[32m"
echo "Startint Grafana Container..."
docker compose up -d grafana

echo ""
echo -e "\e[32m"
echo "Creating custom Postgres config files..."
./postgres/postgres-config.sh
echo "Starting Postgres Container..."
docker compose up -d postgres

echo ""
echo -e "\e[32m"
echo "Starting Telegraf Container..."
docker compose up -d telegraf

echo ""
echo -e "\e[32m"
echo "Starting HammerDB Container..."
docker compose up -d hammerdb

echo ""
echo -e "\e[32m"
echo "All Done!"

export URL="http://$(hostname -I \
  | tr -s ' ' '\n' \
  | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' \
  | grep -vE '^172\.' \
  | head -n1):3000"

echo -e "You can access the Grafana dashboard at the following URL: \e[33m$URL\e[0m"
echo -e "=== Please allow a few minutes for the dashboard panels to fully populate ==="
echo -e "Use \e[33madmin\e[0m for both username and password"
echo ""
echo -e "\e[32m"
echo "Package deployed in $SECONDS seconds!"
echo -e "\e[0m"


echo -e "\e[32m"
read -p "Would you like to run the HammerDB benchmark for PostgreSQL now? (Y/n): " answer
case "$answer" in
    [Yy]* )
        ./RUN-TEST.sh
	;;
    [Nn]* )
        echo "To run tests at another time, execute RUN-TEST.sh script."
	;;
    * )
        echo "Invalid choice. Please run the test manually by executing RUN-TEST.sh script."
	;;
esac
echo -e "\e[0m"