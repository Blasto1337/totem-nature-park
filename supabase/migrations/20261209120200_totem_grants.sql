-- Anonymní návštěvník webu smí volat jen totem_get_availability.
do $$
declare f record;
begin
  for f in select p.oid::regprocedure as sig from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.proname like 'totem\_%' and p.proname <> 'totem_get_availability' loop
    execute format('revoke execute on function %s from public, anon', f.sig);
  end loop;
end $$;
