-- Data modulu Licence a povolení z Excelu „Dokumenty pro agentury a licence MITUR (tracking).xlsx“
-- Sloučené duplicity: AG-01 → MI-02, MI-13 → MI-02, AG-04 → MI-12, AG-05 → MI-05, AG-06 → MI-03, AG-07 → DO-02, NA-01 → DO-02

insert into totem_permit_groups (code, name, description, helpers, sort) values
  ('mitur', 'Licence MITUR', 'Licence ministerstva cestovního ruchu, kategorie Turismo de Aventura (parky a atrakce). Bez ní agentury produkt nesmí prodávat. Platí 2 roky.', null, 1),
  ('agentury', 'Požadavky agentur a DMC', 'Doklady, které agentury chtějí jako podmínku spolupráce (Go Vacation 27. 10.). Připravit jako jeden balík PDF.', null, 2),
  ('dovoz', 'Dovoz zvířat', 'Dovoz zvířat a povolení k chovu.', 'Dario (povolení a úřady v DR), Danka (zoologická dokumentace, Guía de manejo), Peter (legislativa k dovozu, stavba), Sirloandy (místní náležitosti dokladů). Kontakty propojí Adam.', 3),
  ('nakup', 'Nákup zvířat v DR', 'Nákup zvířat od chovatelů v DR. Převod zvířat mezi chovateli uvnitř DR veřejné zdroje podrobně nepopisují, potvrdit u Dirección de Biodiversidad (809 567 4300, linka 7382).', null, 4)
on conflict (code) do nothing;

insert into totem_staff (full_name, role, department, kind, organization, base, position_id, lang, notes)
select 'Šimon Hrabák', 'director', 'management', 'staff', null, 'DR', (select id from totem_positions where title = 'Provozní ředitel' limit 1), 'cs', null
where not exists (select 1 from totem_staff where full_name = 'Šimon Hrabák');
insert into totem_staff (full_name, role, department, kind, organization, base, position_id, lang, notes)
select 'Adam Štiffel', null, 'management', 'external', 'Zoo Kontakt', 'SK', (select id from totem_positions where title = 'Managing director' limit 1), 'cs', null
where not exists (select 1 from totem_staff where full_name = 'Adam Štiffel');
insert into totem_staff (full_name, role, department, kind, organization, base, position_id, lang, notes)
select 'Julia', null, 'animals', 'staff', 'Zoo Kontakt', 'SK', null, 'cs', 'Vedoucí chovu v DR (pravá ruka pro zvířata), zatím v Zoo Kontakt'
where not exists (select 1 from totem_staff where full_name = 'Julia');
insert into totem_staff (full_name, role, department, kind, organization, base, position_id, lang, notes)
select 'Dario', null, 'office', 'extended', null, 'DR', null, 'cs', 'Povolení a úřady v DR'
where not exists (select 1 from totem_staff where full_name = 'Dario');
insert into totem_staff (full_name, role, department, kind, organization, base, position_id, lang, notes)
select 'Danka', null, 'office', 'extended', 'Zoo Kontakt', 'SK', null, 'cs', 'Zoologická dokumentace a povolení, Guía de manejo'
where not exists (select 1 from totem_staff where full_name = 'Danka');
insert into totem_staff (full_name, role, department, kind, organization, base, position_id, lang, notes)
select 'Peter', null, 'office', 'extended', 'Zoo Kontakt', 'SK', null, 'cs', 'Stavba areálu a expozic, legislativa k dovozu'
where not exists (select 1 from totem_staff where full_name = 'Peter');
insert into totem_staff (full_name, role, department, kind, organization, base, position_id, lang, notes)
select 'Sirloandy', null, 'office', 'extended', null, 'DR', null, 'cs', 'Administrativa v DR, místní náležitosti dokladů'
where not exists (select 1 from totem_staff where full_name = 'Sirloandy');
insert into totem_staff (full_name, role, department, kind, organization, base, position_id, lang, notes)
select 'Katarína', null, 'office', 'extended', null, 'SK', null, 'cs', 'Soudní překladatelka SK → ES'
where not exists (select 1 from totem_staff where full_name = 'Katarína');

insert into totem_permits (code, title, description, issuer, online, fee, processing_time, priority, status, owner_id, owner_note, valid_until, renewal_months, note, management_note, related) values
  ('MI-01', 'Doplnění činnosti GREENWEST v DGII (předpoklad)', 'Dnes zapsáno jen „servicios agrícolas“. Pro licenci, vstupné a ITBIS doplnit zoo a přírodní park (CIIU 9103), případně zábavní park (9321), bar a suvenýry', 'DGII, místní správa Abraham Lincoln, Santo Domingo; přesné kódy vybere účetní', 'Ano, Oficina Virtual [ověřit]', '[ověřit]', '[ověřit]', 1, 'missing', null, null, null, null, 'Adam 16. 11.: turistická činnost zapsaná není. Musí být dřív než potvrzení o bezdlužnosti', null, null),
  ('MI-02', 'Licence MITUR (Turismo de Aventura, parky)', 'Licence ministerstva cestovního ruchu, kategorie Turismo de Aventura (parky a atrakce). Bez ní agentury produkt nesmí prodávat

Online žádost, podává se až se všemi podklady', 'MITUR, Av. Cayetano Germosén esq. Av. Gral. Gregorio Luperón, Mirador Sur, Santo Domingo. Tel. 809 221 4660, 829 547 8590. mitur.gob.do, eys.mitur.gob.do', 'Ano, UCTT: profil projektu, nahrání dokladů, platba, sledování', 'RD$ 50 000', 'asi 45 pracovních dní', 1, 'missing', null, null, null, 24, 'Licence MITUR: Podává GREENWEST nebo zmocněnec. Bar a restaurace nepotřebují zvláštní licenci, dokud slouží jen hostům parku (MITUR 12. 11.)
Licence MITUR: Stejná částka i za obnovu (po 2 letech)
Pro agentury: Podrobně na listu Licence MITUR. Platí 2 roky', null, null),
  ('MI-03', 'Potvrzení o bezdlužnosti (Certificación de Cumplimiento de Obligaciones Fiscales)', 'Potvrzení, že firma nemá daňové nedoplatky. Doklad solventnosti pro agentury a vízum NM1, potřebuje ho i MITUR

Firma nemá daňové nedoplatky', 'DGII, dgii.gov.do', 'Ano, Oficina Virtual', 'RD$ 300', 'pár dní', 2, 'unknown', null, null, null, null, 'Licence MITUR: Až po doplnění činnosti v DGII
Pro agentury: Stejný doklad jako potvrzení o bezdlužnosti na listu MITUR', null, null),
  ('MI-04', 'Potvrzení TSS (al día)', 'Firma platí sociální pojištění za zaměstnance', 'Tesorería de la Seguridad Social, tss.gob.do', 'Ano, portál SUIR', 'zdarma', 'hned', 3, 'unknown', null, null, null, null, 'Jde vystavit až s přihlášenými zaměstnanci', null, null),
  ('MI-05', 'Registro Mercantil (výpis z obchodního rejstříku)', 'Certifikát o zápisu v obchodním rejstříku s údaji o firmě, společnících a jednatelích

Výpis z obchodního rejstříku', 'Obchodní komora, nejspíš Cámara de Comercio y Producción de Santo Domingo, camarasantodomingo.do [ověřit]', 'Částečně [ověřit]', 'RD$ 1 700 až 7 800', '[ověřit]', 2, 'unknown', null, null, null, 24, 'Licence MITUR: Stejný doklad jako pro agentury
Pro agentury: Obnovuje se každé 2 roky. Pokud vypršel, nejdřív obnovit', null, null),
  ('MI-06', 'Doklady jednatelů, společníků a zmocněnce', 'Cédula, u cizinců pas nebo rezidence, dočasně i platné obchodní vízum', 'Společníci a jednatelé', 'N/A', null, null, 2, 'unknown', null, null, null, null, 'Úřady můžou chtít přesný formát kopií (orientace, ověření). Ověří Sirloandy', null, null),
  ('MI-07', 'Výpis z rejstříku trestů společníků (certificado de no antecedentes penales)', 'Bezúhonnost hlavních společníků', 'PGR, pgr.gob.do, RD$ 800 (Dominikánci). Slovenští společníci: slovenský výpis s apostilou a překladem', 'S cédulou online, cizinci osobně v Centro de Atención al Ciudadano', 'RD$ 800', '[ověřit]', 2, 'unknown', null, null, null, null, 'MITUR 12. 11. uvádí PGR. Adam 16. 11.: dříve prošel apostilovaný slovenský výpis. Ověřit přes Sirloandy', null, null),
  ('MI-08', 'Plná moc pro zástupce (poder de representación)', 'Jen pokud žádost podává zmocněnec, například Šimon za GREENWEST', 'Notář, pak legalizace podpisu na PGR', 'Ne, osobně', '[ověřit]', '[ověřit]', 2, 'unknown', null, null, null, null, null, null, null),
  ('MI-09', 'Obchodní jméno „Totem Nature Park“ (ONAPI)', 'Registrace obchodního jména, zvážit i ochrannou známku', 'ONAPI, onapi.gov.do', 'Ano, portál E-SERPI', 'RD$ 4 775', 'asi 1 pracovní den', 1, 'unknown', null, null, null, null, 'Nejdřív ověřit, že je jméno volné', null, null),
  ('MI-10', 'Právo užívat pozemek', 'List vlastnictví na žadatele, nebo notářsky ověřená a na PGR legalizovaná smlouva (koupě, opce, nájem)', 'Katastr nebo notář', 'Ne', null, null, 2, 'have', null, null, null, null, 'Adam 16. 11.: doklad máme, pozemek převeden ze zemědělské půdy na rekreační park, poplatky zaplacené. Doplnit, na koho je', null, null),
  ('MI-11', '2 bankovní reference', 'Potvrzení banky o vedení účtu a řádném plnění závazků [ověřit přesný obsah]', 'Banka GREENWEST v DR', 'Ne, na žádost v bance', '[ověřit]', 'pár dní', 2, 'unknown', null, null, null, null, 'GREENWEST má účet v dominikánské bance (Adam 16. 11.)', null, null),
  ('MI-12', 'Pojištění obecných rizik a odpovědnosti (Liability Insurance)', 'Pojištění obecných rizik a odpovědnosti za zranění a škody třetích osob, včetně úrazu zvířetem. Chce agentura i MITUR

Pojistná smlouva na GREENWEST s adresou parku a činností', 'Pojišťovna', 'Ne', 'podle krytí', '[ověřit]', 2, 'unknown', null, null, null, null, 'Licence MITUR: MITUR chce kopii smlouvy, certifikát nestačí. Stejná pojistka jako pro agentury
Pro agentury: Výše krytí podle hodnoty vybavení, návštěvnosti a kapacity. MITUR chce kopii pojistné smlouvy, potvrzení nestačí', null, null),
  ('MI-14', 'No-Objeción od Ministerstva životního prostředí', 'Souhlas ministerstva pro park, navazuje na povolení pro chov zvířat (Guía de manejo)', 'Ministerio de Medio Ambiente y Recursos Naturales, ambiente.gob.do [adresa ověřit]', 'Částečně, zavádí se jednotné online okno [ověřit]', '[ověřit]', 'dlouhé [ověřit]', 1, 'unknown', null, null, null, null, 'Začít hned, dlouhý proces', null, null),
  ('MI-15', 'No-Objeción využití pozemku (uso de suelo)', 'Souhlas s využitím území pro park', 'MITUR, Dirección de Planeamiento y Proyectos (DPP)', 'Žádost a platba online, papíry a převzetí osobně', '[ověřit]', '42 až 56 dní', 1, 'unknown', null, null, null, null, 'Nejpomalejší krok. Budou chtít plány areálu. Souvisí s převodem pozemku na rekreační park', null, null),
  ('MI-16', 'Inspekce MITUR (visto bueno)', 'Kontrola areálu inspektory MITUR na místě', 'Inspektoři MITUR', 'Ne', null, null, 4, 'unknown', null, null, null, null, 'Až s hotovým areálem, poslední krok', null, null),
  ('AG-02', 'Ministry of Public Health authorization (where applicable)', 'Hygienické povolení pro bar a občerstvení, případně potravinářský provoz. Souvisí se zdravotními průkazy personálu', 'MISPAS, provinční správa zdraví La Altagracia [ověřit název a postup]', 'Nevím [ověřit]', '[ověřit]', '[ověřit]', 3, 'unknown', null, null, null, null, null, null, null),
  ('AG-03', 'RNC Certificate', 'Potvrzení, že firma je registrovaná u DGII (název, činnost, stav). Agentura z něj ověřuje, s kým uzavírá smlouvu', 'DGII, Oficina Virtual (Solicitudes, Solicitar Certificación, Inscripción del Contribuyente)', 'Ano, zdarma a okamžitě; osobně s plnou mocí RD$ 300', 'zdarma', 'hned', 2, 'unknown', null, null, null, null, 'GREENWEST GLOBAL GROUP SRL, RNC 132-95471-8, aktivní, běžný režim (ověřeno v DGII 4. 11.). Činnost je zatím jen „servicios agrícolas“, před vystavením doplnit turistickou činnost', null, null),
  ('DO-02', 'Povolení Medio Ambiente k chovu a vystavování zvířat (tenencia, manejo y exhibición)', 'Park smí zvířata držet a vystavovat jen s autorizací Medio Ambiente; vystavovat se smí jen v zařízení schváleném ministerstvem (Resolución 0047-2025)

Bez něj park nesmí zvířata chovat a vystavovat; číslo uvádět v nabídkách, na webu a na GYG

Agentury ho v seznamu nemají, ale konkurence ho uvádí jako záruku péče (Monkey Home: VABP-12504, č. DB/075). Navazuje na Guía de manejo', 'Dirección de Biodiversidad, Viceministerio de Áreas Protegidas y Biodiversidad', 'Ano, přes VUCE (vuce.gob.do)', '[ověřit]', '3 až 15 pracovních dní, s inspekcí', 1, 'unknown', (select id from totem_staff where full_name = 'Dario' limit 1), 'Dario?', null, null, 'Pro agentury: Číslo povolení uvádět v nabídkách, na webu a na GYG (výstup 5, část F)
Dovoz zvířat: Na čí jméno je vydané a jaké má číslo (výstup 5, část F)
Nákup zvířat v DR: Postup: žádost ve VUCE, kontrola dokumentů, inspekce, monitoring druhů, pak autorizace a pravidelné kontroly. Každé nové zvíře nahlásit do registru [ověřit]', null, null),
  ('DO-01', 'Komplexní povolení na celou parcelu', 'Souhrnné povolení pro provoz parku na celém pozemku, podle vedení základ dalších kroků', '[ověřit úřad: Medio Ambiente nebo MITUR]', '[ověřit]', '[ověřit]', '[ověřit]', 1, 'in_progress', null, null, null, null, 'Adam 23. 11.: část procesů běží, podklady doplnit a koordinovat s úřady přes Daria', null, 'Licence MITUR: No-Objeción Medio Ambiente a uso de suelo'),
  ('DO-03', 'Dovoz primátů (saimiri) po změně legislativy', 'Nové podmínky dovozu primátů do DR, změna omezila část trhu a zpřísnila podmínky', '[ověřit úřad a postup]', '[ověřit]', '[ověřit]', '[ověřit]', 1, 'unknown', null, null, null, null, 'Informace od Petera (call 23. 11.). Může posunout lednový odlet i otevření. Veřejný předpis ke změně pravidel pro primáty jsme nenašli, zdroj je zatím jen Peter. Pro srovnání: podle Medio Ambiente bylo v roce 2025 dovezeno 40 saimiri ze Surinamu pro tematický park (Diario Libre 4. 10. 2025, list Zdroje č. 11)', null, 'Termín otevření, výstup 7'),
  ('DO-04', 'Dovozní povolení Medio Ambiente a CITES podle druhů', 'Permiso de importación od Dirección de Biodiversidad: formulář žádosti, průvodní dopis, osvědčení o původu, předem ohlásit dovoz. U druhů CITES (primáti, ary a další papoušci, tukani, lenochodi a další podle přílohy) navíc originál vývozního CITES certifikátu země původu, kopie ani prošlé certifikáty se nepřijímají. Po dovozu povinná registrace zvířat u Dirección de Biodiversidad', 'Dirección de Biodiversidad, Ministerio de Medio Ambiente (orgán CITES v DR); vývozní certifikát vydává orgán CITES země vývozu', '[ověřit]', '[ověřit]', 'Dovozní povolení platí 30 dní od vydání; vyřízení [ověřit]', 2, 'unknown', null, null, null, null, 'Guía de manejo mají části o dovozu', null, 'Guía de manejo'),
  ('DO-05', 'Veterinární osvědčení a karanténa při dovozu', 'Zoosanitární certifikát ze země původu; dovozce formálně oznamuje dovoz Dirección General de Ganadería. Karanténa po příjezdu [ověřit]', 'Ministerio de Agricultura, Dirección General de Ganadería (DIGEGA); certifikát vydává veterinární správa země vývozu', '[ověřit]', '[ověřit]', '[ověřit]', 2, 'unknown', null, null, null, null, null, null, 'Smluvní veterinář (výstup 4)'),
  ('DO-06', 'Guía de manejo pro 7 skupin druhů', 'Příručky chovu pro úřady: saimiri, tukani, papoušci, leguáni, lenochodi, krokodýli, hroznýšovci', 'Zpracovává Danka (Slovensko)', 'N/A', null, null, 2, 'in_progress', (select id from totem_staff where full_name = 'Danka' limit 1), null, null, null, 'Návrhy jsou ve složce Dokumenty k expozicím pro úřady', null, 'Povolení Medio Ambiente'),
  ('DO-07', 'Doklady o původu a evidence zvířat', 'Pro každé zvíře doklad o nabytí a původu, značení (čip, kroužek) a evidence', 'Dodavatel zvířat, Zoo Kontakt', 'N/A', null, null, 2, 'unknown', null, null, null, null, null, null, 'CITES'),
  ('DO-08', 'Smluvní veterinář a veterinární dozor', 'Úřady i agentury chtějí veterinární dozor nad chovem', 'Smluvní veterinář v DR', 'N/A', 'asi 700 USD měsíčně', null, 3, 'missing', null, null, null, null, 'Výstup 4: veterinář externě', null, 'Pro agentury, výstup 4'),
  ('NA-02', 'Ověření chovatele: registrovaný zoocriadero', 'Prodávat smí jen chovatel s licencí, povolením a smlouvou od Medio Ambiente (Ley 333-15).', 'Chovatel, ověřit u Dirección de Biodiversidad', 'N/A', null, 'před každým nákupem', 1, 'unknown', null, 'Chovatel', null, null, 'Chtít kopii licence a registru chovu, ověřit platnost na ministerstvu', null, null),
  ('NA-03', 'Doklad o původu zvířete (certificado de origen)', 'Prokazuje legální původ a odchov v zajetí; ministerstvo ho chce u registrace', 'Chovatel (zoocriadero)', 'N/A', null, 'při nákupu', 2, 'unknown', null, 'Chovatel', null, null, 'Pro každé zvíře zvlášť, s identifikací (čip, kroužek, fotografie)', null, 'Dovoz: doklady o původu'),
  ('NA-04', 'Veterinární osvědčení (certificado zoosanitario)', 'Zdravotní stav zvířete; patří k žádosti o registraci tenencie', 'Veterinář chovatele, případně Dirección General de Ganadería (DIGEGA) [ověřit]', '[ověřit]', '[ověřit]', 'před převozem', 2, 'unknown', null, 'Chovatel', null, null, 'Po příjezdu karanténa a prohlídka našim veterinářem a Julií', null, 'Dovoz: veterinární osvědčení'),
  ('NA-05', 'Kontrola chráněných a původních druhů', 'Ohrožené druhy (národní Lista roja, CITES) nesmí být loveny, chytány, prodávány ani drženy bez povolení (Ley 64-00, čl. 140). Týká se hlavně původních druhů: leguán nosorožčí, krokodýl americký, hroznýšovec, místní papoušci', 'Dirección de Biodiversidad', 'N/A', null, 'před výběrem druhů', 1, 'unknown', null, 'My', null, null, 'U těchto druhů jen ověřený odchov v zajetí s doklady, nikdy z volné přírody nebo od pouličních prodejců; leguáni a papoušci patří mezi nejčastěji zabavovaná zvířata', null, 'Guía de manejo'),
  ('NA-06', 'Povolení k převozu zvířat v rámci DR', 'Zda je pro převoz od chovatele do parku potřeba samostatné povolení nebo průvodní doklad', 'Dirección de Biodiversidad, DIGEGA [ověřit]', '[ověřit]', '[ověřit]', '[ověřit]', 2, 'unknown', null, 'Chovatel i my?', null, null, 'Veřejné zdroje to nepopisují, ověřit telefonicky', null, null),
  ('NA-07', 'Kupní smlouva a faktura s NCF', 'Doklad o koupi pro účetnictví a pro ministerstvo (prueba de procedencia)', 'Chovatel', 'N/A', null, 'při nákupu', 3, 'unknown', null, 'Chovatel', null, null, 'Na GREENWEST, s popisem druhu a identifikací zvířete', null, 'Účetní (výstup 4)'),
  ('NA-08', 'Aktualizace evidence zvířat v parku', 'Každé zvíře zapsat do evidence parku a nahlásit ministerstvu podle autorizace', 'Julia (vedoucí chovu)', 'N/A', null, 'po příjezdu', 3, 'unknown', (select id from totem_staff where full_name = 'Julia' limit 1), null, null, null, null, null, null)
on conflict (code) do nothing;

insert into totem_permit_group_items (group_id, permit_id, sort)
select g.id, p.id, v.sort from (values
  ('mitur', 'MI-01', 1),
  ('mitur', 'MI-02', 2),
  ('mitur', 'MI-03', 3),
  ('mitur', 'MI-04', 4),
  ('mitur', 'MI-05', 5),
  ('mitur', 'MI-06', 6),
  ('mitur', 'MI-07', 7),
  ('mitur', 'MI-08', 8),
  ('mitur', 'MI-09', 9),
  ('mitur', 'MI-10', 10),
  ('mitur', 'MI-11', 11),
  ('mitur', 'MI-12', 12),
  ('mitur', 'MI-14', 14),
  ('mitur', 'MI-15', 15),
  ('mitur', 'MI-16', 16),
  ('agentury', 'MI-02', 1),
  ('agentury', 'AG-02', 2),
  ('agentury', 'AG-03', 3),
  ('agentury', 'MI-12', 4),
  ('agentury', 'MI-05', 5),
  ('agentury', 'MI-03', 6),
  ('agentury', 'DO-02', 7),
  ('dovoz', 'DO-01', 1),
  ('dovoz', 'DO-02', 2),
  ('dovoz', 'DO-03', 3),
  ('dovoz', 'DO-04', 4),
  ('dovoz', 'DO-05', 5),
  ('dovoz', 'DO-06', 6),
  ('dovoz', 'DO-07', 7),
  ('dovoz', 'DO-08', 8),
  ('nakup', 'DO-02', 1),
  ('nakup', 'NA-02', 2),
  ('nakup', 'NA-03', 3),
  ('nakup', 'NA-04', 4),
  ('nakup', 'NA-05', 5),
  ('nakup', 'NA-06', 6),
  ('nakup', 'NA-07', 7),
  ('nakup', 'NA-08', 8)
) as v(gcode, pcode, sort)
join totem_permit_groups g on g.code = v.gcode
join totem_permits p on p.code = v.pcode
on conflict do nothing;

insert into totem_permit_dependencies (permit_id, depends_on_id)
select a.id, b.id from (values
  ('MI-03', 'MI-01'),
  ('AG-03', 'MI-01'),
  ('MI-02', 'MI-03'),
  ('MI-02', 'MI-04'),
  ('MI-02', 'MI-05'),
  ('MI-02', 'MI-06'),
  ('MI-02', 'MI-07'),
  ('MI-02', 'MI-09'),
  ('MI-02', 'MI-10'),
  ('MI-02', 'MI-11'),
  ('MI-02', 'MI-12'),
  ('MI-02', 'MI-14'),
  ('MI-02', 'MI-15'),
  ('MI-16', 'MI-02'),
  ('MI-14', 'DO-02'),
  ('DO-02', 'DO-06'),
  ('DO-04', 'DO-02'),
  ('NA-08', 'DO-02')
) as v(a, b)
join totem_permits a on a.code = v.a
join totem_permits b on b.code = v.b
on conflict do nothing;

insert into totem_permit_sources (code, title, kind, summary, url, location) values
  (1, 'Medio Ambiente: Autorización de mantenimiento, tenencia, manejo y exhibición (katalog služeb, služba č. 12)', 'official', 'Autorizace parku k držení a vystavování volně žijících zvířat, postup přes VUCE, inspekce, doba vyřízení 3 až 15 pracovních dní, poplatek podle Resolución 0024/2010', 'https://ambiente.gob.do/catalogo-servicios/servicio-detalle/?servicio=12', null),
  (2, 'Observicios.gob.do: Autorización de registro, tenencia, manejo y exhibición (služba 5237)', 'official', 'Seznam dokladů: formulář žádosti, zoosanitární certifikát, osvědčení o původu', 'https://observicios.gob.do/services/5237', null),
  (3, 'Ley 333-15 Sectorial de Biodiversidad (text, Senát DR)', 'official', 'Zoocriaderos a tematické parky potřebují licenci, povolení a smlouvu od Medio Ambiente', 'https://memoriahistorica.senadord.gob.do/server/api/core/bitstreams/5d822eec-3950-4d79-a72a-67cc744e6575/content', null),
  (4, 'Ley 64-00 General sobre Medio Ambiente y Recursos Naturales (text, Aduanas DR)', 'official', 'Zákaz lovu, odchytu, obchodu, držení a vystavování ohrožených druhů bez povolení (čl. 140); základní zákon pro všechna povolení', 'https://www.aduanas.gob.do/media/rdsmtqpn/64-00_sobre_medio_ambiente_y_recursos_naturales.pdf', null),
  (5, 'Decreto 1288-04, Reglamento para el Comercio de Fauna y Flora Silvestres (Medio Ambiente)', 'official', 'Prováděcí předpis k CITES v DR: dovoz, vývoz a obchod se zvířaty', 'https://ambiente.gob.do/en/wp/download/1744/decretos/293560/dec1288-04-y-reglamento-para-fauna-y-flora-silvestre.pdf', null),
  (6, 'Medio Ambiente: formulář a požadavky pro vývoz, reexport a dovoz rostlin a zvířat', 'official', 'Země určení vydává dovozní CITES povolení před vývozním; u přísně chráněných druhů jen chov v zajetí; povolení Medio Ambiente nenahrazuje zoosanitární povolení Ministerstva zemědělství', 'https://ambiente.gob.do/wp/download/443/permisos-y-autorizaciones/22779/formulario-para-exportacion-de-plantas-animales-productos-y-o-derivados.pdf', null),
  (7, 'VUCE: Procesos y leyes (seznam povolení a právní základ)', 'official', 'Povolení „Autorización importación animales silvestres“ v systému VUCE, právní základ Ley 64-00 a Resolución 550 (přistoupení k CITES)', 'https://vucerd.gob.do/media/1748/procesosyleyes.pdf', null),
  (8, 'Resolución 0047-2025 Medio Ambiente (vLex)', 'official', 'Vystavování volně žijících a exotických zvířat jen v zařízeních schválených Medio Ambiente', 'https://do.vlex.com/vid/resolucion-n-0047-2025-1088223378', null),
  (9, 'Diario Libre 9. 8. 2025: zákaz vystavování fauny na plážích a veřejných místech', 'media', 'Výklad Resolución 0047-2025, kdo ji podepsal a od kdy platí', 'https://diariolibre.com/planeta/medioambiente/2025/08/09/prohibida-la-exhibicion-de-fauna-silvestre-en-playas-y-rios/3208848', null),
  (10, 'Diario Libre 2. 10. 2025: Qué se necesita para importar un animal exótico a RD', 'media', 'Postup dovozu: dovozní povolení od Dirección de Biodiversidad (platí 30 dní), formulář, dopis, oznámení Dirección de Ganadería, zoosanitární certifikát, osvědčení o původu, originál CITES, registrace', 'https://diariolibre.com/planeta/medioambiente/2025/10/02/que-se-necesita-para-importar-un-animal-exotico-a-rd/3265556', null),
  (11, 'Diario Libre 4. 10. 2025: Casi 200 animales exóticos han ingresado a RD', 'media', 'V roce 2025 dovezeno 40 saimiri ze Surinamu pro tematický park, dovoz primátů tedy v roce 2025 probíhal', 'https://diariolibre.com/planeta/medioambiente/2025/10/04/casi-200-animales-exoticos-han-ingresado-a-rd-entre-2024-y-2025/3266243', null),
  (12, 'Aduanas DR: bulletin VUCE a DIGEGA k dovozu zvířat', 'official', 'Dovozní povolení Dirección General de Ganadería se vyřizují a platí přes VUCE (bulletin je pro domácí zvířata, pro exoty ověřit)', 'https://www.aduanas.gob.do/media/on3hb5t4/boletin-import-animales-domesticos-vuce.pdf', null),
  (13, 'N Digital 25. 7. 2022: povolení k držení šelem', 'media', 'Orientační poplatek za povolení k držení: RD$75 000 za kus (údaj pro šelmy z roku 2022)', 'https://n.com.do/2022/07/25/permiso-para-tener-felinos-en-rd-supera-los-rd75000-desde-2018-no-se-importan-tigres-al-pais/', null),
  (14, 'Diario Libre 13. 3. 2026: iguanas, pericos y flamencos lideran lista de animales incautados', 'media', 'V roce 2025 zabaveno 67 zvířat, nejčastěji leguáni a papoušci; schváleno 953 povolení k dovozu a vývozu', 'https://diariolibre.com/planeta/medioambiente/2026/03/13/iguanas-pericos-y-flamencos-lideran-lista-de-animales-incautados/3468694', null),
  (15, 'Call s Adamem 23. 11. 2026', 'internal', 'Komplexní povolení na parcelu, změna legislativy k dovozu primátů (od Petera), koordinace přes Daria a Danku', null, 'Přepis callu (Dominikána/Harmonogram)'),
  (16, 'Guía de manejo pro 7 skupin druhů (Zookontakt, Danka)', 'internal', 'Příručky chovu pro úřady včetně částí o dovozu', null, 'Složka Dokumenty k expozicím pro úřady'),
  (17, 'Výstup 4 Organizační struktura a personální plán', 'internal', 'Externí smluvní veterinář, asi 700 USD měsíčně; evidence zvířat vede Julia', null, 'Složka Harmonogram přípravné fáze')
on conflict (code) do nothing;

insert into totem_permit_source_links (source_id, permit_id, note)
select s.id, p.id, v.note from (values
  (1, 'DO-02', null),
  (2, 'DO-02', null),
  (2, 'NA-03', null),
  (2, 'NA-04', null),
  (3, 'NA-02', null),
  (4, 'NA-05', null),
  (4, 'DO-02', null),
  (4, 'DO-04', null),
  (5, 'DO-04', null),
  (6, 'DO-04', null),
  (6, 'DO-05', null),
  (7, 'DO-04', null),
  (8, 'DO-02', null),
  (9, 'DO-02', null),
  (10, 'DO-04', null),
  (10, 'DO-05', null),
  (10, 'DO-07', null),
  (11, 'DO-03', null),
  (12, 'DO-05', null),
  (13, 'DO-02', 'poplatek'),
  (14, 'NA-05', 'kontext'),
  (15, 'DO-01', null),
  (15, 'DO-03', null),
  (16, 'DO-04', null),
  (16, 'DO-06', null),
  (17, 'DO-08', null),
  (17, 'NA-08', null)
) as v(scode, pcode, note)
join totem_permit_sources s on s.code = v.scode
join totem_permits p on p.code = v.pcode
on conflict do nothing;
