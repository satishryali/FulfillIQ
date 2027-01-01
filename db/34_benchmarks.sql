create or replace package fi_benchmark as
  procedure run;
end;
/
create or replace package body fi_benchmark as
  procedure run is
    v_load varchar2(36);
    v_start timestamp;
    v_result clob;
    v_elapsed interval day to second;
    procedure record_timing(p_name varchar2) is
    begin
      v_elapsed := sys_extract_utc(systimestamp) - v_start;
      insert into fi_query_timings (load_id, query_name, duration_ms)
      values (v_load, p_name, round(1000 * (
        extract(day from v_elapsed) * 86400 + extract(hour from v_elapsed) * 3600
          + extract(minute from v_elapsed) * 60 + extract(second from v_elapsed)), 2));
    end;
  begin
    select max(load_id) keep (dense_rank last order by finished_at) into v_load
    from fi_load_audit where status = 'succeeded';
    if v_load is null then
      raise_application_error(-20004, 'Load a dataset before running benchmarks.');
    end if;
    v_start := sys_extract_utc(systimestamp);
    v_result := fi_dashboard.summary();
    record_timing('Dashboard summary');
    v_start := sys_extract_utc(systimestamp);
    v_result := fi_order_metrics.search_orders(null, null, null, null, '2017-01-01', '2018-12-31', null, 1, 25);
    record_timing('Order search');
    v_start := sys_extract_utc(systimestamp);
    v_result := fi_seller_metrics.performance(1, 25);
    record_timing('Seller performance');
    v_start := sys_extract_utc(systimestamp);
    v_result := fi_product_metrics.categories();
    record_timing('Category analytics');
  end;
end;
/
