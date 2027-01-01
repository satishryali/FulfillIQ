create or replace package fi_loading as
  procedure publish_batch(p_load varchar2);
end;
/
create or replace package body fi_loading as
  procedure publish_batch(p_load varchar2) is
    v_status fi_load_audit.status%type;
    v_orders number;
  begin
    select status into v_status from fi_load_audit where load_id = p_load for update;
    if v_status <> 'running' then
      raise_application_error(-20002, 'Batch is not running.');
    end if;

    fi_validation.stage_batch(p_load);
    fi_dedup.publish_batch(p_load);
    select count(*) into v_orders from fi_orders;
    if v_orders = 0 then
      raise_application_error(-20003, 'No valid orders to publish.');
    end if;
    fi_delivery_sla.refresh_facts;
    fi_audit.finish_batch(p_load, 'succeeded');
  end;
end;
/
