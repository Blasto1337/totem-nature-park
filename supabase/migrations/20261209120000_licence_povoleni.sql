-- =====================================================================
-- Totem Nature Park · Licence a povolení
-- Sekce v adminu ředitele: karty (okruhy) a v každé kanban dokladů.
--
-- Okruhy:  Licence MITUR, Požadavky agentur a DMC, Dovoz zvířat, Nákup zvířat v DR
-- Doklad:  jeden záznam, i když patří do víc okruhů (pojistka, Registro
--          Mercantil, bezdlužnost, povolení Medio Ambiente...). Posune se
--          jednou a změní se ve všech kanbanech.
-- Owner:   člověk z adresáře totem_staff, tedy i externí a rozšířený tým
--          bez přihlášení (Adam, Dario, Danka...).
-- Závislosti: doklad čeká na jiný doklad, dokud ten není „Máme“.
-- Platnost: doklad ve stavu „Máme“ s platností se před koncem vrátí
--          do „K obnově“ a ředitel dostane upozornění.
-- =====================================================================

-- Sloupce kanbanu v tomto pořadí:
--   unknown     Nevíme, ověřit
--   missing     Chybí
--   in_progress Vyřizujeme
--   submitted   Podáno, čeká na úřad
--   have        Máme
--   renewal     K obnově (platnost brzy končí)
--   not_needed  Není potřeba (v kanbanu skryté)
create type totem_permit_status as enum ('unknown', 'missing', 'in_progress', 'submitted', 'have', 'renewal', 'not_needed');

create table totem_permit_groups (
  id           uuid primary key default gen_random_uuid(),
  code         text not null unique,          -- mitur, agentury, dovoz, nakup
  name         text not null,
  description  text,
  helpers      text,                          -- kdo pomáhá (poznámka k okruhu)
  sort         int not null default 0,
  active       boolean not null default true,
  created_at   timestamptz not null default now()
);
comment on table totem_permit_groups is 'Karty v sekci Licence: okruhy dokladů (MITUR, agentury, dovoz a nákup zvířat).';

create table totem_permits (
  id                  uuid primary key default gen_random_uuid(),
  code                text not null unique,           -- MI-02, AG-03, DO-04, NA-01...
  title               text not null,
  description         text,                           -- co to je a k čemu
  issuer              text,                           -- kdo vydává, kde
  online              text,
  fee                 text,
  processing_time     text,
  priority            smallint not null default 2 check (priority between 1 and 4),  -- 1 hned, 2 brzy, 3 před otevřením, 4 až po otevření
  status              totem_permit_status not null default 'unknown',
  owner_id            uuid references totem_staff (id) on delete set null,
  owner_note          text,                           -- volný text, když owner není osoba (Chovatel, My)
  valid_until         date,
  renewal_months      int check (renewal_months > 0), -- po kolika měsících se obnovuje
  remind_days_before  int not null default 60,
  note                text,                           -- poznámka Šimon
  management_note     text,                           -- doplní vedení (Adam)
  related             text,                           -- souvisí s (volný text)
  document_id         uuid references totem_documents (id) on delete set null,  -- naskenovaný doklad
  file_path           text,                           -- Supabase Storage
  status_changed_at   timestamptz not null default now(),
  created_by          uuid references totem_staff (id),
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);
create index on totem_permits (status);
create index on totem_permits (owner_id);
comment on table totem_permits is 'Doklady a povolení. Jeden doklad = jeden záznam, do okruhů se řadí přes totem_permit_group_items.';

create table totem_permit_group_items (
  group_id   uuid not null references totem_permit_groups (id) on delete cascade,
  permit_id  uuid not null references totem_permits (id) on delete cascade,
  sort       int not null default 0,
  primary key (group_id, permit_id)
);
create index on totem_permit_group_items (permit_id);

create table totem_permit_dependencies (
  permit_id      uuid not null references totem_permits (id) on delete cascade,
  depends_on_id  uuid not null references totem_permits (id) on delete cascade,
  note           text,
  primary key (permit_id, depends_on_id),
  check (permit_id <> depends_on_id)
);
create index on totem_permit_dependencies (depends_on_id);
comment on table totem_permit_dependencies is 'Doklad permit_id nejde dokončit, dokud depends_on_id není Máme (nebo Není potřeba).';

create table totem_permit_comments (
  id          uuid primary key default gen_random_uuid(),
  permit_id   uuid not null references totem_permits (id) on delete cascade,
  author_id   uuid references totem_staff (id) on delete set null,
  body        text not null,
  created_at  timestamptz not null default now()
);
create index on totem_permit_comments (permit_id, created_at desc);

create table totem_permit_sources (
  id          uuid primary key default gen_random_uuid(),
  code        int unique,                    -- číslo z listu Zdroje
  title       text not null,
  kind        text check (kind in ('official', 'media', 'internal')),
  summary     text,                          -- co z něj máme
  url         text,
  location    text,                          -- interní zdroj: kde ho najít
  created_at  timestamptz not null default now()
);

create table totem_permit_source_links (
  source_id  uuid not null references totem_permit_sources (id) on delete cascade,
  permit_id  uuid not null references totem_permits (id) on delete cascade,
  note       text,
  primary key (source_id, permit_id)
);
create index on totem_permit_source_links (permit_id);

-- ---------------------------------------------------------------------
-- Automatika
-- ---------------------------------------------------------------------
create or replace function totem_permits_touch() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  if tg_op = 'INSERT' or new.status is distinct from old.status then
    new.status_changed_at := now();
  end if;
  return new;
end $$;
create trigger totem_permits_touch before insert or update on totem_permits
for each row execute function totem_permits_touch();

create trigger totem_permits_audit after insert or update or delete on totem_permits
for each row execute function totem_audit_trigger();

-- Hlídání platnosti: doklady, kterým se blíží konec, přesune do „K obnově“
-- a pošle upozornění ředitelům. Spouštět jednou denně (pg_cron nebo Edge Function),
-- případně při otevření sekce v adminu.
create or replace function totem_permit_check_expiry() returns int
language plpgsql security definer set search_path = public as $$
declare v_n int;
begin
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

-- ---------------------------------------------------------------------
-- Pohledy pro kanban a karty
-- ---------------------------------------------------------------------
create view totem_permit_board with (security_invoker = on) as
select p.*,
       o.full_name as owner_name,
       o.organization as owner_organization,
       coalesce(d.blocked_by, '{}') as blocked_by,
       coalesce(cardinality(d.blocked_by), 0) > 0 as is_blocked,
       (p.valid_until is not null and p.valid_until <= current_date + p.remind_days_before) as is_expiring,
       coalesce(g.group_codes, '{}') as group_codes,
       coalesce(c.comments, 0) as comments
from totem_permits p
left join totem_staff o on o.id = p.owner_id
left join lateral (
  select array_agg(dp.code order by dp.code) as blocked_by
  from totem_permit_dependencies x
  join totem_permits dp on dp.id = x.depends_on_id
  where x.permit_id = p.id and dp.status not in ('have', 'not_needed')
) d on true
left join lateral (
  select array_agg(gr.code order by gr.sort) as group_codes
  from totem_permit_group_items gi join totem_permit_groups gr on gr.id = gi.group_id
  where gi.permit_id = p.id
) g on true
left join lateral (
  select count(*)::int as comments from totem_permit_comments cm where cm.permit_id = p.id
) c on true;
comment on view totem_permit_board is 'Kartičky kanbanu: doklad, owner, blokace závislostmi, blížící se konec platnosti, okruhy.';

create view totem_permit_group_progress with (security_invoker = on) as
select gr.id as group_id, gr.code, gr.name, gr.sort,
       count(p.id) filter (where p.status <> 'not_needed')                          as total,
       count(p.id) filter (where p.status = 'have')                                 as have,
       count(p.id) filter (where p.status in ('in_progress', 'submitted'))          as in_progress,
       count(p.id) filter (where p.status = 'missing')                              as missing,
       count(p.id) filter (where p.status = 'unknown')                              as unknown,
       count(p.id) filter (where p.status = 'renewal')                              as renewal,
       count(p.id) filter (where b.is_blocked and p.status not in ('have', 'not_needed')) as blocked,
       count(p.id) filter (where p.priority = 1 and p.status not in ('have', 'not_needed')) as urgent_open,
       min(p.valid_until) filter (where p.status in ('have', 'renewal'))            as next_expiry,
       round(100.0 * count(p.id) filter (where p.status = 'have')
             / nullif(count(p.id) filter (where p.status <> 'not_needed'), 0))      as pct_done
from totem_permit_groups gr
left join totem_permit_group_items gi on gi.group_id = gr.id
left join totem_permits p on p.id = gi.permit_id
left join totem_permit_board b on b.id = p.id
where gr.active
group by gr.id;
comment on view totem_permit_group_progress is 'Souhrn na karty okruhů: kolik máme z kolika, co visí, co je blokované, nejbližší konec platnosti.';

-- ---------------------------------------------------------------------
-- Přístupová práva
-- Ředitel a kancelář všechno. Owner s přihlášením vidí a mění své doklady
-- a může k nim psát komentáře. Okruhy a zdroje čte každý zaměstnanec.
-- ---------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['totem_permit_groups', 'totem_permits', 'totem_permit_group_items', 'totem_permit_dependencies',
                           'totem_permit_comments', 'totem_permit_sources', 'totem_permit_source_links'] loop
    execute format('alter table %I enable row level security', t);
    execute format('create policy %I on %I for all to authenticated using (totem_has_role(''director'', ''office'')) with check (totem_has_role(''director'', ''office''))', t || '_management', t);
  end loop;
  foreach t in array array['totem_permit_groups', 'totem_permit_group_items', 'totem_permit_dependencies',
                           'totem_permit_sources', 'totem_permit_source_links'] loop
    execute format('create policy %I on %I for select to authenticated using (totem_current_staff_id() is not null)', t || '_staff_read', t);
  end loop;
end $$;

create policy totem_permits_owner_read on totem_permits for select to authenticated
  using (owner_id = totem_current_staff_id());
create policy totem_permits_owner_update on totem_permits for update to authenticated
  using (owner_id = totem_current_staff_id()) with check (owner_id = totem_current_staff_id());
create policy totem_permit_comments_owner on totem_permit_comments for select to authenticated
  using (exists (select 1 from totem_permits p where p.id = permit_id and p.owner_id = totem_current_staff_id()));
create policy totem_permit_comments_owner_write on totem_permit_comments for insert to authenticated
  with check (author_id = totem_current_staff_id()
              and exists (select 1 from totem_permits p where p.id = permit_id and p.owner_id = totem_current_staff_id()));

revoke execute on function totem_permit_check_expiry() from public, anon;
grant execute on function totem_permit_check_expiry() to authenticated, service_role;
