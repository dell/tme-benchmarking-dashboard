03/13/2026 - Remove CONTRIBUTING and CODE_OF_CONDUCT empty files as they don't seem to be required. Adjusted README for clearer instructions.

03/02/2026 - Added high ulimit/shm settings to postgres and hammerdg containers to be able to handle a high number of virtual users. Modifued postgres-config.sh script to add extra tuning parameters. Added test run output history into RUN-TEST.sh and run-output.txt results file + file cleanup in uninstall-tig-ph.sh.
Proper test for docker package during deployment.
Changed DB init to set number of warehouses to number of virtual users.

02/27/2026 - Adjusted all disk queris in Grafana to more accurately reflect Linux iostat output. Added 2 decimal points to disk latency panel. Adjusted interval variable on Postgres panels. Added copyright header to shell script files. 

02/19/2026 - Removed hardcoded username and password for iDRAC in telegraf.conf. Modified the deployment script to prompt instead. Also added error checking for the retrieved iDRAC URL. Adjusted the uninstall script accordingly as well.

02/17/2026 - Added optimizations for InfluxDB, twekaed Grafana queries for more accurate data visualizations.

01/20/2026 - Moved postgres data (pgdata) to reside on the data drive under postgres folder. Adjusted some panels. Added .gitignore and other changes per standard.

12/18/2025 - Added HammerDB tcl script for benchmark runs and added RUN-TEST.sh to propmt for virtual users and execute the benchmark.

12/9/2025 - Tweaked CPU panel to display Cores and Threads.
Adjusted docker-compose to provide priviledged access for telegraf container to be able to properly read host disk metrics. Adjusted Disk IO Wait Times panel.

12/8/2025 - Added scripts to deploy scripts to grab server IP and produce a URL for Grafana at the end. Also adjusted how Iflux Token anr IDRAC URL token is creted and replaced. Tweaked the Dashboard

12/5/2025 - Added scripts into deploy script to grab iDRAC URL and inject it into telegraf config as as variable.