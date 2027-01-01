whenever sqlerror exit sql.sqlcode rollback
set serveroutput on
@@guard.sql

declare
  v_summary clob;
  v_page clob;
  v_detail clob;
  v_orders number;
  v_total number;
  v_delayed number;
  v_succeeded number;
  v_privileges number;
begin
  v_summary := fi_dashboard.summary();
  select json_value(v_summary, '$.totalOrders' returning number),
         json_value(v_summary, '$.totalRevenue' returning number),
         json_value(v_summary, '$.delayedOrders' returning number)
  into v_orders, v_total, v_delayed from dual;

  if nvl(v_orders, -1) <> 4 or nvl(v_total, -1) <> 367 or nvl(v_delayed, -1) <> 1 then
    raise_application_error(-20010, 'Load the CSV files in data/fixture before running this check.');
  end if;

  v_page := fi_order_metrics.search_orders(null, null, null, 'delivered', '2018-04-01', '2018-04-02', null, 2, 1);
  select json_value(v_page, '$.total' returning number) into v_orders from dual;
  v_detail := fi_order_metrics.order_detail('e0000000000000000000000000000001');
  if nvl(v_orders, -1) <> 2 or not json_exists(v_detail, '$.items[1]') then
    raise_application_error(-20011, 'Order search or detail check failed.');
  end if;

  select count(*) into v_succeeded from fi_load_audit where status = 'succeeded';
  if v_succeeded = 0 then
    raise_application_error(-20012, 'No successful audit record found.');
  end if;

  select count(*) into v_privileges from session_privs
    where privilege like '% ANY %' or privilege in ('DROP USER', 'ALTER USER', 'CREATE USER');
  if v_privileges <> 0 then
    raise_application_error(-20013, 'The disposable schema must not have administrative privileges.');
  end if;

  dbms_output.put_line('FulfillIQ fixture and schema privilege checks passed.');
end;
/
exit success
