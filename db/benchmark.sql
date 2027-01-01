whenever sqlerror exit sql.sqlcode rollback
set linesize 130
@@guard.sql
exec fi_benchmark.run
commit;
column query_name format a24
column load_id format a38
select query_name, duration_ms, load_id
from (
  select t.*, row_number() over(partition by query_name order by measured_at desc) as rn
  from fi_query_timings t
)
where rn = 1
order by query_name;
exit success
