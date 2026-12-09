-- Přihlášení (Supabase Auth) sdílí víc projektů v jedné databázi:
-- funkce Totemu smí volat jen zaměstnanec Totemu nebo server (service_role).
create or replace function totem_generate_slots(p_from date, p_to date) returns int
language plpgsql security definer set search_path = public as $$
declare
v_mode text := coalesce((select value #>> '{}' from totem_settings where key = 'ticket_mode'), 'slot');
v_cap int := coalesce((select (value)::text::int from totem_settings where key = 'slot_capacity'), 40);
v_times jsonb := coalesce((select value from totem_settings where key = 'slot_times'), '["09:30","13:00"]'::jsonb);
v_day_cap int := coalesce((select (value)::text::int from totem_settings where key = 'day_capacity'), 80);
d date;
tm text;
n int := 0;
begin
if auth.uid() is not null and not totem_has_role('director', 'office') then raise exception 'NOT_ALLOWED'; end if;
for d in select generate_series(p_from, p_to, interval '1 day')::date loop
if v_mode = 'free' then
insert into totem_time_slots (slot_date, starts_at, capacity) values (d, null, v_day_cap) on conflict do nothing;
n := n + 1;
else
for tm in select jsonb_array_elements_text(v_times) loop
insert into totem_time_slots (slot_date, starts_at, capacity) values (d, tm::time, v_cap) on conflict do nothing;
n := n + 1;
end loop;
end if;
end loop;
return n;
end $$;
create or replace function totem_permit_check_expiry() returns int
language plpgsql security definer set search_path = public as $$
declare v_n int;
begin
if auth.uid() is not null and totem_current_staff_id() is null then raise exception 'NOT_ALLOWED'; end if;
with x as (
update totem_permits p set status = 'renewal'
where p.status = 'have' and p.valid_until is not null
and p.valid_until <= current_date + p.remind_days_before
returning p.id, p.title, p.valid_until
), n as (
insert into totem_notifications (staff_id, title, body, link)
select s.id, 'Doklad k obnově', x.title || ' platí do ' || to_char(x.valid_until, 'DD. MM. YYYY') || '.', 'licence/doklad/' || x.id
from x cross join totem_staff s
where s.role = 'director' and s.active
returning 1
)
select count(*) into v_n from x;
return v_n;
end $$;
-- triggerové funkce nikdo volat nepotřebuje (spouštějí se samy)
revoke execute on function totem_audit_trigger() from authenticated;
revoke execute on function totem_stock_from_feeding() from authenticated;
revoke execute on function totem_stock_from_medication() from authenticated;
revoke execute on function totem_stock_from_sale() from authenticated;
revoke execute on function totem_stock_default_location() from authenticated;
revoke execute on function totem_permits_touch() from authenticated;
alter function totem_new_booking_code() set search_path = public;
alter function totem_stock_default_location() set search_path = public;
alter function totem_permits_touch() set search_path = public;
