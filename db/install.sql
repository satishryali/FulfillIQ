whenever sqlerror exit sql.sqlcode rollback
whenever oserror exit failure rollback
set define off
@@guard.sql
@@10_audit.sql
@@11_entities.sql
@@12_facts.sql
@@20_validation.sql
@@21_dedup.sql
@@22_loading.sql
@@30_order_metrics.sql
@@31_seller_metrics.sql
@@32_dashboard.sql
@@33_products.sql
@@34_benchmarks.sql
select name, type, line, position, text from user_errors order by name, type, sequence;
declare
  invalid_count number;
begin
  select count(*) into invalid_count from user_objects where status = 'INVALID';
  if invalid_count > 0 then
    raise_application_error(-20001, 'Invalid schema objects remain; see diagnostics above.');
  end if;
end;
/
exit success
