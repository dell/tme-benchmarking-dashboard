dbset db pg
dbset bm TPC-C
diset connection pg_host $env(DB_HOST)
diset connection pg_port $env(DB_PORT)
diset tpcc pg_user $env(DB_USER)
diset tpcc pg_pass $env(DB_PASS)
diset tpcc pg_superuser $env(DB_USER)
diset tpcc pg_superuserpass $env(DB_PASS)
diset tpcc pg_count_ware $env(VU)
diset tpcc pg_partition true
diset tpcc pg_num_vu $env(VU)
diset tpcc pg_storage_engine innodb

buildschema
