# Modern TIG Stack for InfluxDB 3 with PostgreSQL and HammerDB

# Note:
# Server Bennchmarking package are licensed under the Apache 2.0 license. Once an end-user initiates Server Bennchmarking, that end-user will deploy other open-source and/or third-party software that is licensed separately by 
# their respective developer communities and/or third parties. For a comprehensive list of software and their licenses, click here. Dell (or any other contributors) shall have no liability regarding 
# (and no responsibility to provide support for) an end-users use of any open-source and/or third-party software and Server Bennchmarking users are solely responsible for ensuring that they are complying with all such licenses. 
# Server Bennchmarking is provided “as is” without any warranty, express or implied. Dell (or any other contributors) shall have no liability for any direct, indirect, incidental, punitive, special, or consequential damages for an 
# end-user’s use of Server Bennchmarking.

TIG Stack is an arconym for the following three open source technologies that seamless work together to collect, store, analyze and monitor real time data from almost anything such as servers, APIs, IoT devices or even your smart coffee machine!

1. **T**elegraf to collect system metrics and write to InflxDB
2. **I**nfluxDB 3 (Core or Enterprise version) as the timeseries database
3. **G**rafana as the data visualization tool that frequently queries metrics from InfluxDB 3 tables.

### Pre-requisites: Dell server with iDRAC online, iDRAC credentials and one NIC with Internet access
## This Package will deploy TIG + Postgres and HammerDB

# Steps:

## 1. Run the Deploy Script, it will Deploy TIG + PostgreSQL + HammerDB
```sh
./TIG-PH-Deploy.sh
```
# Once the package is deployed, the script will produce a Grafana dashboard URL

## 2. Access the Grafana Dashboard:
- Open YOUR_HOST_IP:3000 from your browser 
- Login with credentials from .env (default: admin/admin)
- Navigate to "Demo Dashboard" under Dashboards

## 3. Run HammerDB Benchmarks
- Execute RUN-TEST.sh script and enter the number of virtual users once prompted. It will execute the Benchmark run based on the number of users entered. The dashboard can then be observed for load.

## 4. Stopping the TIG Stack & Removing Data

### Run the uninstall script, It will stop all containers, remove all volumes and images.
```sh
uninstall-tig-ph.sh
```