-- =====================================================================
-- Totem Nature Park · Licence: španělský popis a „kdo vydává“
-- description_es a issuer_es ukazuje admin ve španělštině a angličtině,
-- v CZ a SK zůstává české description a issuer.
-- =====================================================================

alter table totem_permits add column if not exists description_es text;
alter table totem_permits add column if not exists issuer_es text;
comment on column totem_permits.description_es is 'Co to je a k čemu, španělsky (pro tým v DR).';
comment on column totem_permits.issuer_es is 'Kdo vydává a kde, španělsky.';

-- úklid po sloučení duplicit: stejná věta dvakrát
update totem_permits set description = 'Potvrzení, že firma nemá daňové nedoplatky. Doklad solventnosti pro agentury a vízum NM1, potřebuje ho i MITUR' where code = 'MI-03' and description like '%' || E'\n\n' || 'Firma nemá daňové nedoplatky';
update totem_permits set description = 'Certifikát o zápisu v obchodním rejstříku (výpis) s údaji o firmě, společnících a jednatelích' where code = 'MI-05' and description like '%' || E'\n\n' || 'Výpis z obchodního rejstříku';

update totem_permits p set description_es = v.d, issuer_es = v.i
from (values
  ('MI-01', 'Hoy solo está registrada la actividad «servicios agrícolas». Para la licencia, la venta de entradas y el ITBIS hay que añadir zoológico y parque natural (CIIU 9103), o parque de diversiones (9321), además de bar y tienda de recuerdos.',
            'DGII, Administración Local Abraham Lincoln, Santo Domingo; los códigos exactos los elige el contador'),
  ('MI-02', 'Licencia del Ministerio de Turismo, categoría Turismo de Aventura (parques y atracciones). Sin ella las agencias no pueden vender el producto.' || E'\n\n' || 'Solicitud en línea, se presenta cuando estén todos los documentos.',
            'MITUR, Av. Cayetano Germosén esq. Av. Gral. Gregorio Luperón, Mirador Sur, Santo Domingo. Tel. 809 221 4660, 829 547 8590. mitur.gob.do, eys.mitur.gob.do'),
  ('MI-03', 'Certifica que la empresa no tiene deudas fiscales. Prueba de solvencia para las agencias y para la visa NM1; también la pide MITUR.',
            'DGII, dgii.gov.do'),
  ('MI-04', 'Certifica que la empresa paga la seguridad social de sus empleados.',
            'Tesorería de la Seguridad Social, tss.gob.do'),
  ('MI-05', 'Certificado de inscripción en el Registro Mercantil con los datos de la empresa, sus socios y gerentes.',
            'Cámara de Comercio y Producción donde está inscrita la empresa, probablemente la de Santo Domingo, camarasantodomingo.do [verificar]'),
  ('MI-06', 'Cédula; para extranjeros, pasaporte o residencia, y de forma temporal una visa de negocios vigente.',
            'Socios y gerentes'),
  ('MI-07', 'Acredita que los socios principales no tienen antecedentes penales.',
            'PGR, pgr.gob.do, RD$ 800 (dominicanos). Socios eslovacos: certificado eslovaco apostillado y traducido'),
  ('MI-08', 'Solo si la solicitud la presenta un apoderado, por ejemplo Šimon en nombre de GREENWEST.',
            'Notario, y luego legalización de la firma en la PGR'),
  ('MI-09', 'Registro del nombre comercial; valorar también registrar la marca.',
            'ONAPI, onapi.gov.do'),
  ('MI-10', 'Título de propiedad a nombre del solicitante, o contrato notarizado y legalizado en la PGR (compraventa, opción o arrendamiento).',
            'Catastro o notario'),
  ('MI-11', 'Cartas del banco que confirman la cuenta y el buen cumplimiento de las obligaciones [verificar el contenido exacto].',
            'Banco de GREENWEST en RD'),
  ('MI-12', 'Seguro de riesgos generales y responsabilidad civil por lesiones y daños a terceros, incluidos los accidentes con animales. Lo piden las agencias y MITUR.' || E'\n\n' || 'Póliza a nombre de GREENWEST con la dirección y la actividad del parque.',
            'Aseguradora'),
  ('MI-14', 'Aprobación del ministerio para el parque; depende del permiso de tenencia de animales (Guías de manejo).',
            'Ministerio de Medio Ambiente y Recursos Naturales, ambiente.gob.do [verificar dirección]'),
  ('MI-15', 'Aprobación del uso del terreno para el parque.',
            'MITUR, Dirección de Planeamiento y Proyectos (DPP)'),
  ('MI-16', 'Inspección del parque en el lugar por inspectores de MITUR.',
            'Inspectores de MITUR'),
  ('AG-02', 'Permiso sanitario para el bar y la cafetería, o para la manipulación de alimentos. Está relacionado con los certificados de salud del personal.',
            'MISPAS, Dirección Provincial de Salud de La Altagracia [verificar nombre y trámite]'),
  ('AG-03', 'Confirma que la empresa está inscrita en la DGII (nombre, actividad, estado). La agencia lo usa para verificar con quién firma el contrato.',
            'DGII, Oficina Virtual (Solicitudes, Solicitar Certificación, Inscripción del Contribuyente)'),
  ('DO-01', 'Permiso general para operar el parque en toda la parcela; según la dirección, es la base de los demás pasos.',
            '[verificar la institución: Medio Ambiente o MITUR]'),
  ('DO-02', 'El parque solo puede tener y exhibir animales con la autorización de Medio Ambiente, y solo en instalaciones aprobadas por el ministerio (Resolución 0047-2025).' || E'\n\n' || 'Sin ella el parque no puede tener ni exhibir animales; el número se indica en las ofertas, en la web y en GYG.' || E'\n\n' || 'Las agencias no lo piden, pero la competencia lo muestra como garantía de buen cuidado (Monkey Home: VABP-12504, n.º DB/075). Se basa en las Guías de manejo.',
            'Dirección de Biodiversidad, Viceministerio de Áreas Protegidas y Biodiversidad'),
  ('DO-03', 'Nuevas condiciones para importar primates a RD; el cambio redujo la oferta y endureció los requisitos.',
            '[verificar institución y trámite]'),
  ('DO-04', 'Permiso de importación de la Dirección de Biodiversidad: formulario de solicitud, carta de presentación, certificado de origen y aviso previo de la importación. Para especies CITES (primates, guacamayos y otros loros, tucanes, perezosos y otras según el apéndice) además el original del certificado CITES de exportación del país de origen; no se aceptan copias ni certificados vencidos. Después de la importación es obligatorio registrar los animales en la Dirección de Biodiversidad.',
            'Dirección de Biodiversidad, Ministerio de Medio Ambiente (autoridad CITES de RD); el certificado de exportación lo emite la autoridad CITES del país exportador'),
  ('DO-05', 'Certificado zoosanitario del país de origen; el importador notifica formalmente la importación a la Dirección General de Ganadería. Cuarentena a la llegada [verificar].',
            'Ministerio de Agricultura, Dirección General de Ganadería (DIGEGA); el certificado lo emiten los servicios veterinarios del país exportador'),
  ('DO-06', 'Manuales de manejo para las autoridades: saimiris, tucanes, loros, iguanas, perezosos, cocodrilos y boas.',
            'Los elabora Danka (Eslovaquia)'),
  ('DO-07', 'Para cada animal, documento de adquisición y origen, marcaje (microchip, anilla) y registro.',
            'Proveedor de los animales, Zoo Kontakt'),
  ('DO-08', 'Las autoridades y las agencias piden supervisión veterinaria de los animales.',
            'Veterinario contratado en RD'),
  ('NA-02', 'Solo puede vender un criador con licencia, permiso y contrato de Medio Ambiente (Ley 333-15).',
            'El criador; verificar en la Dirección de Biodiversidad'),
  ('NA-03', 'Demuestra el origen legal y la cría en cautiverio; el ministerio lo pide para el registro.',
            'El criador (zoocriadero)'),
  ('NA-04', 'Estado de salud del animal; forma parte de la solicitud de registro de tenencia.',
            'Veterinario del criador, o Dirección General de Ganadería (DIGEGA) [verificar]'),
  ('NA-05', 'Las especies amenazadas (Lista Roja nacional, CITES) no se pueden cazar, capturar, vender ni tener sin permiso (Ley 64-00, art. 140). Afecta sobre todo a especies nativas: iguana rinoceronte, cocodrilo americano, boa de La Española y loros locales.',
            'Dirección de Biodiversidad'),
  ('NA-06', 'Saber si para trasladar los animales del criador al parque hace falta un permiso propio o un documento de acompañamiento.',
            'Dirección de Biodiversidad, DIGEGA [verificar]'),
  ('NA-07', 'Prueba de la compra para la contabilidad y para el ministerio (prueba de procedencia).',
            'El criador'),
  ('NA-08', 'Inscribir cada animal en el registro del parque y notificarlo al ministerio según la autorización.',
            'Julia (jefa de cuidadores)')
) as v(code, d, i)
where p.code = v.code and p.description_es is null;
