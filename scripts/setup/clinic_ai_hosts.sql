-- Network access for the AI demo: only the hosts it calls, not '*'. install_dbms_cloud.sh runs this twice,
-- in the root container and in the pluggable database. DBMS_CLOUD needs both. If the root one is missing,
-- its calls fail with a misleading ORA-20401 "Authorization failed".
declare
   type t_names is table of varchar2(200);
   l_hosts      t_names := t_names('generativelanguage.googleapis.com', '*.objectstorage.us-ashburn-1.oci.customer-oci.com');
   l_principals t_names := t_names('C##CLOUD$SERVICE');
begin
   if sys_context('userenv', 'con_name') <> 'CDB$ROOT' then
      l_principals := t_names('C##CLOUD$SERVICE', upper('&schema'));
   end if;

   for h in 1 .. l_hosts.count loop
      for p in 1 .. l_principals.count loop
         dbms_network_acl_admin.append_host_ace(
            host       => l_hosts(h),
            lower_port => 443,
            upper_port => 443,
            ace        => xs$ace_type(privilege_list => xs$name_list('http'),
                                      principal_name => l_principals(p),
                                      principal_type => xs_acl.ptype_db));
      end loop;
   end loop;
   commit;
end;
/
