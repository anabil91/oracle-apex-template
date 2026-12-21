-- DBA part of the AI demo, in the pluggable database. Run by install_dbms_cloud.sh, which defines &schema.
grant execute on c##cloud$service.dbms_cloud    to &schema;
grant execute on c##cloud$service.dbms_cloud_ai to &schema;
grant create mining model, create credential    to &schema;
