#!/bin/sh
set -e

echo "Substituting variables in Grafana provisioning templates..."

# Replace placeholders in template
envsubst < /etc/grafana/provisioning/datasources/influxdb.yml.template \
         > /etc/grafana/provisioning/datasources/influxdb.yml

echo "Final datasource config:"
cat /etc/grafana/provisioning/datasources/influxdb.yml

# Start Grafana
exec /run.sh
