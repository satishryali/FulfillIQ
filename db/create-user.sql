whenever sqlerror exit sql.sqlcode rollback
set define off
begin
  if sys_context('USERENV','CON_NAME') <> 'FREEPDB1' then
    raise_application_error(-20000, 'Connect to the disposable FREEPDB1 pluggable database.');
  end if;
end;
/
create user FULFILLIQ_LAB identified by FulfillIQ_Local_123
  default tablespace users quota 4G on users;
grant create session, create table, create view, create procedure to FULFILLIQ_LAB;
