-- =====================================================================
-- Totem Nature Park · Licence: oficiální španělské názvy dokladů
-- Hlavní název (title) je oficiální název používaný v DR, aby se v něm
-- vyznal i místní tým (Sirloandy, Dario) a úřady. Český název zůstává
-- v title_cs a admin ho v CZ a SK ukáže jako podtitulek.
-- =====================================================================

alter table totem_permits add column if not exists title_cs text;
comment on column totem_permits.title is 'Oficiální název dokladu v DR (španělsky).';
comment on column totem_permits.title_cs is 'Český název pro orientaci (admin ho ukazuje v CZ a SK).';

update totem_permits p set title_cs = coalesce(p.title_cs, p.title), title = v.es
from (values
  ('MI-01', 'Actualización de la actividad económica en el RNC (DGII)'),
  ('MI-02', 'Licencia de Operación MITUR (Turismo de Aventura, parques)'),
  ('MI-03', 'Certificación de Cumplimiento de Obligaciones Fiscales (DGII)'),
  ('MI-04', 'Certificación de la TSS de estar al día'),
  ('MI-05', 'Certificado de Registro Mercantil (Cámara de Comercio y Producción)'),
  ('MI-06', 'Documentos de identidad de gerentes, socios y apoderado'),
  ('MI-07', 'Certificado de No Antecedentes Penales de los socios (PGR)'),
  ('MI-08', 'Poder de representación (notarizado y legalizado en la PGR)'),
  ('MI-09', 'Registro de Nombre Comercial «Totem Nature Park» (ONAPI)'),
  ('MI-10', 'Documento de derecho de uso del terreno (título o contrato)'),
  ('MI-11', 'Dos referencias bancarias'),
  ('MI-12', 'Póliza de seguro de responsabilidad civil y riesgos generales'),
  ('MI-14', 'No Objeción del Ministerio de Medio Ambiente'),
  ('MI-15', 'No Objeción de Uso de Suelo (MITUR, DPP)'),
  ('MI-16', 'Inspección de MITUR (visto bueno)'),
  ('AG-02', 'Permiso sanitario del Ministerio de Salud Pública (MISPAS), si aplica'),
  ('AG-03', 'Certificación de Inscripción en el RNC (DGII)'),
  ('DO-01', 'Permiso integral del parque para toda la parcela'),
  ('DO-02', 'Autorización de tenencia, manejo y exhibición de fauna silvestre (Medio Ambiente)'),
  ('DO-03', 'Importación de primates (Saimiri) según la nueva normativa'),
  ('DO-04', 'Permiso de importación de fauna silvestre y certificados CITES por especie'),
  ('DO-05', 'Certificado zoosanitario y cuarentena de importación (DIGEGA)'),
  ('DO-06', 'Guías de manejo para 7 grupos de especies'),
  ('DO-07', 'Certificados de origen y registro de los animales'),
  ('DO-08', 'Veterinario contratado y supervisión veterinaria'),
  ('NA-02', 'Verificación del criador: zoocriadero registrado'),
  ('NA-03', 'Certificado de origen del animal'),
  ('NA-04', 'Certificado zoosanitario del animal'),
  ('NA-05', 'Verificación de especies protegidas y nativas'),
  ('NA-06', 'Permiso de traslado de animales dentro de la RD'),
  ('NA-07', 'Contrato de compraventa y factura con NCF'),
  ('NA-08', 'Actualización del registro de animales del parque')
) as v(code, es)
where p.code = v.code and p.title_cs is null;

-- u dvou dokladů z listu agentur byl původní název anglicky, česky takto
update totem_permits set title_cs = 'Hygienické povolení ministerstva zdravotnictví (kde je potřeba)' where code = 'AG-02';
update totem_permits set title_cs = 'Osvědčení o registraci RNC' where code = 'AG-03';
