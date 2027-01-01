whenever sqlerror exit sql.sqlcode rollback
whenever oserror exit failure rollback
set define off
@@guard.sql

begin
  for obj in (
    select object_type, object_name from user_objects
    where object_type in ('VIEW', 'PACKAGE', 'TABLE')
      and regexp_like(object_name, '^(FI_|RAW_|STG_)[A-Z0-9_]+$')
    order by case object_type when 'VIEW' then 1 when 'PACKAGE' then 2 else 3 end
  ) loop
    if obj.object_type = 'TABLE' then
      execute immediate 'drop table ' || dbms_assert.enquote_name(obj.object_name) || ' cascade constraints purge';
    else
      execute immediate 'drop ' || obj.object_type || ' ' || dbms_assert.enquote_name(obj.object_name);
    end if;
  end loop;
end;
/
@@install.sql
