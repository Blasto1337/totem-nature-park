-- =====================================================================
-- Totem Nature Park · Licence: španělsky i krátká pole
-- online_es, fee_es a processing_time_es ukazuje admin ve španělštině
-- a angličtině, v CZ a SK zůstávají česká pole.
-- =====================================================================

alter table totem_permits add column if not exists online_es text;
alter table totem_permits add column if not exists fee_es text;
alter table totem_permits add column if not exists processing_time_es text;

update totem_permits p set online_es = v.o, fee_es = v.f, processing_time_es = v.t
from (values
  ('AG-02', 'No sabemos [verificar]', '[verificar]', '[verificar]'),
  ('AG-03', 'Sí, gratis y al instante; en persona con poder RD$ 300', 'gratis', 'al instante'),
  ('DO-01', '[verificar]', '[verificar]', '[verificar]'),
  ('DO-02', 'Sí, por la VUCE (vuce.gob.do)', '[verificar]', '3 a 15 días hábiles, con inspección'),
  ('DO-03', '[verificar]', '[verificar]', '[verificar]'),
  ('DO-04', '[verificar]', '[verificar]', 'El permiso de importación vale 30 días desde su emisión; trámite [verificar]'),
  ('DO-05', '[verificar]', '[verificar]', '[verificar]'),
  ('DO-06', 'N/A', null, null),
  ('DO-07', 'N/A', null, null),
  ('DO-08', 'N/A', 'unos 700 USD al mes', null),
  ('MI-01', 'Sí, Oficina Virtual [verificar]', '[verificar]', '[verificar]'),
  ('MI-02', 'Sí, UCTT: perfil del proyecto, carga de documentos, pago y seguimiento', 'RD$ 50 000', 'unos 45 días hábiles'),
  ('MI-03', 'Sí, Oficina Virtual', 'RD$ 300', 'pocos días'),
  ('MI-04', 'Sí, portal SUIR', 'gratis', 'al instante'),
  ('MI-05', 'En parte [verificar]', 'RD$ 1 700 a 7 800', '[verificar]'),
  ('MI-06', 'N/A', null, null),
  ('MI-07', 'En línea con cédula; extranjeros en persona en el Centro de Atención al Ciudadano', 'RD$ 800', '[verificar]'),
  ('MI-08', 'No, en persona', '[verificar]', '[verificar]'),
  ('MI-09', 'Sí, portal E-SERPI', 'RD$ 4 775', 'aprox. 1 día hábil'),
  ('MI-10', 'No', null, null),
  ('MI-11', 'No, se piden en el banco', '[verificar]', 'pocos días'),
  ('MI-12', 'No', 'según la cobertura', '[verificar]'),
  ('MI-14', 'En parte, se está implantando una ventanilla única en línea [verificar]', '[verificar]', 'largo [verificar]'),
  ('MI-15', 'Solicitud y pago en línea; documentos y entrega en persona', '[verificar]', '42 a 56 días'),
  ('MI-16', 'No', null, null),
  ('NA-02', 'N/A', null, 'antes de cada compra'),
  ('NA-03', 'N/A', null, 'al comprar'),
  ('NA-04', '[verificar]', '[verificar]', 'antes del traslado'),
  ('NA-05', 'N/A', null, 'antes de elegir las especies'),
  ('NA-06', '[verificar]', '[verificar]', '[verificar]'),
  ('NA-07', 'N/A', null, 'al comprar'),
  ('NA-08', 'N/A', null, 'a la llegada')
) as v(code, o, f, t)
where p.code = v.code and p.online_es is null and p.fee_es is null and p.processing_time_es is null;
