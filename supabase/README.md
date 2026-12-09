# Databáze Totem Admin (Supabase)

Jedna databáze pro celý park: lidé, zvířata, sklad, nákupy, bar a shop, rezervace, partneři, finance, provoz a licence.

**Stav:** nahráno do Supabase 9. 12. 2026. Databáze je sdílená s dalšími projekty (Samosber bez prefixu, Viktoria s `vik_`), proto mají všechny tabulky, pohledy, typy a funkce Totemu prefix `totem_` (třeba `totem_staff`, `totem_get_availability()`). Přihlášení (Supabase Auth) je pro všechny projekty společné, do Totemu se ale dostane jen člověk zapsaný v `totem_staff` s rolí.

- `migrations/20261118120000_totem_admin_schema.sql` tabulky, vazby, automatika a přístupová práva
- `migrations/20261119090000_sklad.sql` sklad: místa skladu, příjemky, převody, výdej, odpisy, inventury
- `migrations/20261119100000_pokladna_finance.sql` uzávěrka pokladny baru a shopu do financí
- `migrations/20261126090000_tym_organizace.sql` organizační struktura (pozice, počty pro fázi 1 a 2, kdo komu podléhá) a kontakty na tým
- `migrations/20261209120000_licence_povoleni.sql` licence a povolení: okruhy (karty), doklady, závislosti, ownery, komentáře, zdroje, hlídání platnosti
- `migrations/20261209120100_licence_data.sql` data z Excelu „Dokumenty pro agentury a licence MITUR (tracking)“: 4 okruhy, 32 dokladů, závislosti, zdroje a lidé z rozšířeného týmu
- `migrations/20261209120200_totem_grants.sql` anonymní návštěvník smí volat jen `totem_get_availability()`
- `migrations/20261209120300_totem_hardening.sql` funkce Totemu nezavolá přihlášený uživatel jiného projektu
- `seed.sql` výchozí nastavení, ceník vstupů (ukázkové ceny), účty, druhy zvířat, expozice a pozice z organizační struktury

## Jak to nahrát

**Přes web Supabase:** v projektu otevři SQL Editor, vlož celý soubor s migrací a spusť. Potom stejně `seed.sql`.

**Přes Supabase CLI:**

```bash
supabase link --project-ref <ref-projektu>
supabase db push
psql "$DATABASE_URL" -f supabase/seed.sql
```

Pak vytvoř termíny na pár měsíců dopředu:

```sql
select totem_generate_slots(current_date, current_date + 90);
```

A zapni automatický úklid nezaplacených rezervací (rozšíření pg_cron v Database › Extensions):

```sql
select cron.schedule('totem-expire-holds', '* * * * *', 'select totem_expire_holds()');
select cron.schedule('totem-permit-expiry', '0 11 * * *', 'select totem_permit_check_expiry()');
```

## Jak to drží pohromadě

| Co se stane | Co udělá databáze sama |
|---|---|
| Někdo potvrdí příjemku (naskladnění) | navýší zásoby i se šarží a expirací, přepočítá nákupní cenu, nákup označí jako naskladněný, zapíše výdaj a při neúplné dodávce upozorní ředitele |
| Někdo potvrdí inventuru | rozdíly proti systému zapíše jako pohyby, nic se nepřepisuje |
| Ošetřovatel zapíše krmení | odečte krmivo ze skladu |
| Veterinář zapíše podání léku | odečte lék i se šarží ze skladu, zůstane v historii zvířete |
| Ana namarkuje prodej na baru | odečte zboží ze skladu a spočítá účtenku |
| Ana uzavře den (`totem_close_register`) | spočítá tržby podle způsobu platby, zapíše příjmy do financí rozdělené na bar a shop, rozdíl v pokladně zvlášť a při rozdílu od 5 USD upozorní ředitele |
| Host zaplatí na webu | rezervace se přepne na zaplaceno, vznikne vstupenka s QR a příjem i poplatek PayPalu ve financích |
| Obsluha naskenuje QR | ověří platnost, datum a že vstupenka ještě nebyla použita |
| Doklad ve stavu Máme se blíží konci platnosti (`totem_permit_check_expiry`) | přesune ho do K obnově a upozorní ředitele |
| Kdokoliv změní peníze, sklad, léčiva, zvířata nebo doklady | zapíše se do historie změn (`totem_audit_log`) |

## Licence a povolení

Sekce v adminu ředitele: karty okruhů (Licence MITUR, Požadavky agentur a DMC, Dovoz zvířat, Nákup zvířat v DR) a v každé kanban dokladů.

- Sloupce kanbanu = `totem_permit_status`: `unknown` Nevíme, ověřit · `missing` Chybí · `in_progress` Vyřizujeme · `submitted` Podáno, čeká na úřad · `have` Máme · `renewal` K obnově · `not_needed` Není potřeba (skryté)
- Jeden doklad je jeden záznam, i když patří do víc okruhů (`totem_permit_group_items`)
- Kartičky čte admin z pohledu `totem_permit_board` (owner, blokace závislostmi, blížící se konec platnosti), souhrn na karty z `totem_permit_group_progress`
- Owner je kdokoliv z `totem_staff`, i externí a rozšířený tým bez přihlášení; owner s přihlášením vidí a posouvá své doklady

## Přístupy

- **Ředitel a kancelář** (`director`, `office`) vidí a mění všechno.
- **Chov a veterina** (`head_keeper`, `keeper`, `vet`) zvířata, krmení, veterinu, šarže a incidenty.
- **Bar a vstup** (`bar`, `gate`, `guide`) pokladnu, rezervace a skener.
- **Každý** svoje směny, docházku, dovolené, úkoly, upozornění a nákupní košíky.
- **Návštěvník webu** nevidí žádnou tabulku, jen volné kapacity přes `totem_get_availability()`.

Zaměstnanec se do adminu přihlásí účtem v Supabase Auth, který se propojí přes `totem_staff.auth_user_id`.

## Co ještě chybí pro ostrý provoz

1. **Edge Functions pro web:** vytvořit rezervaci (`totem_hold_booking`) a PayPal objednávku, přijmout PayPal webhook (`totem_confirm_payment`), poslat e‑mail a WhatsApp s QR.
2. **Napojit admin a web** na tuhle databázi místo ukázkových dat v prohlížeči (`demo-store.js`).
3. **Úložiště souborů** (Supabase Storage) pro fotky účtenek, úkolů, zvířat a dokumenty.
4. **Fiskální doklady (NCF / e‑CF):** probrat s místní účetní, pole pro ně v databázi už jsou.
