create table fi_load_audit (
  load_id varchar2(36) primary key,
  status varchar2(12) not null check (status in ('running', 'succeeded', 'failed')),
  started_at timestamp default sys_extract_utc(systimestamp) not null,
  finished_at timestamp,
  rows_processed number default 0 not null,
  rows_rejected number default 0 not null,
  duration_seconds number,
  error_message varchar2(400)
);

create unique index fi_one_running_ix on fi_load_audit (case when status = 'running' then 1 end);

create table fi_rejected (
  load_id varchar2(36) references fi_load_audit(load_id),
  dataset varchar2(30) not null,
  source_row number not null,
  reason varchar2(400) not null,
  primary key (load_id, dataset, source_row)
);

create table fi_query_timings (
  load_id varchar2(36) references fi_load_audit(load_id),
  query_name varchar2(64) not null,
  measured_at timestamp default sys_extract_utc(systimestamp) not null,
  duration_ms number not null
);

create or replace package fi_audit as
  procedure start_batch(p_load varchar2);
  procedure progress(p_load varchar2, p_rows number);
  procedure finish_batch(p_load varchar2, p_status varchar2, p_error varchar2 default null);
  function batch_status(p_load varchar2) return clob;
  function last_load return clob;
end;
/
create or replace package body fi_audit as
  procedure start_batch(p_load varchar2) is
  begin
    insert into fi_load_audit (load_id, status) values (p_load, 'running');
    commit;
  end;

  procedure progress(p_load varchar2, p_rows number) is
  begin
    update fi_load_audit set rows_processed = p_rows where load_id = p_load and status = 'running';
  end;

  procedure finish_batch(p_load varchar2, p_status varchar2, p_error varchar2 default null) is
    v_finished timestamp := sys_extract_utc(systimestamp);
  begin
    update fi_load_audit a
    set status = p_status,
        finished_at = v_finished,
        duration_seconds = extract(day from (v_finished - started_at)) * 86400
                         + extract(hour from (v_finished - started_at)) * 3600
                         + extract(minute from (v_finished - started_at)) * 60
                         + extract(second from (v_finished - started_at)),
        rows_rejected = (select count(*) from fi_rejected r where r.load_id = p_load),
        error_message = p_error
    where a.load_id = p_load and a.status = 'running';
  end;

  function batch_status(p_load varchar2) return clob is
    v_result clob;
  begin
    select json_object(
      'loadId' value load_id, 'status' value status,
      'startedAt' value to_char(started_at, 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
      'finishedAt' value to_char(finished_at, 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
      'rowsProcessed' value rows_processed, 'rowsRejected' value rows_rejected,
      'durationSeconds' value round(duration_seconds, 2),
      'rowsPerSecond' value round(rows_processed / nullif(duration_seconds, 0), 1),
      'errorMessage' value error_message returning clob)
    into v_result from fi_load_audit where load_id = p_load;
    return v_result;
  exception when no_data_found then return null;
  end;

  function last_load return clob is
    v_latest varchar2(36);
    v_success varchar2(36);
    v_load clob;
    v_timings clob;
    v_result clob;
  begin
    select max(load_id) keep (dense_rank last order by started_at) into v_latest from fi_load_audit;
    select max(load_id) keep (dense_rank last order by finished_at) into v_success
    from fi_load_audit where status = 'succeeded';
    v_load := batch_status(v_latest);
    select coalesce(json_arrayagg(json_object('name' value query_name, 'durationMs' value duration_ms,
      'measuredAt' value to_char(measured_at, 'YYYY-MM-DD"T"HH24:MI:SS"Z"'))
      order by query_name returning clob), to_clob('[]')) into v_timings
    from (
      select t.*, row_number() over (partition by query_name order by measured_at desc) as rn
      from fi_query_timings t where load_id = v_success
    ) where rn = 1;
    select json_object('lastLoad' value v_load format json,
      'lastSuccessfulBatch' value v_success, 'queryTimings' value v_timings format json returning clob)
    into v_result from dual;
    return v_result;
  end;
end;
/
