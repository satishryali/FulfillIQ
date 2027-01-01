begin
  if sys_context('USERENV','SESSION_USER') <> 'FULFILLIQ_LAB' or
     sys_context('USERENV','CURRENT_SCHEMA') <> 'FULFILLIQ_LAB' then
    raise_application_error(-20000, 'Run as the disposable FULFILLIQ_LAB schema owner.');
  end if;
end;
/
