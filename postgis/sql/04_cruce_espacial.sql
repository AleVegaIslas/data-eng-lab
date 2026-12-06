-- 1) Tiendas de abarrotes por alcaldía, con área y densidad
SELECT a.nomgeo                                        AS alcaldia,
       count(d.id)                                     AS tiendas,
       round((ST_Area(a.geom) / 1e6)::numeric, 1)      AS km2,
       round((count(d.id) / (ST_Area(a.geom) / 1e6))::numeric, 1)
                                                       AS tiendas_por_km2
FROM inegi.alcaldias a
LEFT JOIN inegi.denue_abarrotes d
       ON ST_Intersects(a.geom, d.geom)
GROUP BY a.gid, a.nomgeo, a.geom
ORDER BY tiendas_por_km2 DESC;


-- 2) ¿Cuántas AGEB urbanas no tienen ninguna tienda de abarrotes?
SELECT count(*)                              AS total_ageb,
       count(*) FILTER (WHERE tiendas = 0)   AS ageb_sin_tiendas
FROM (
    SELECT g.gid, count(d.id) AS tiendas
    FROM inegi.ageb_urbana g
    LEFT JOIN inegi.denue_abarrotes d
           ON ST_Intersects(g.geom, d.geom)
    GROUP BY g.gid
) s;

-- 3) ¿Cuántas tiendas quedan FUERA de todas las AGEB urbanas?
SELECT count(*) AS fuera_de_ageb_urbana
FROM inegi.denue_abarrotes d
WHERE NOT EXISTS (
    SELECT 1 FROM inegi.ageb_urbana g
    WHERE ST_Intersects(g.geom, d.geom)
);


-- 4) ¿En qué alcaldías están las tiendas fuera de AGEB urbana?
SELECT a.nomgeo AS alcaldia, count(*) AS tiendas_rurales
FROM inegi.denue_abarrotes d
JOIN inegi.alcaldias a ON ST_Intersects(a.geom, d.geom)
WHERE NOT EXISTS (
    SELECT 1 FROM inegi.ageb_urbana g
    WHERE ST_Intersects(g.geom, d.geom)
)
GROUP BY 1
ORDER BY 2 DESC;

-- 5) ¿Qué localidad les asignó el propio DENUE?
--    (cve_loc = '0001' es la cabecera urbana de cada alcaldía)
SELECT d.cve_loc = '0001' AS es_localidad_urbana_principal,
       count(*)
FROM inegi.denue_abarrotes d
WHERE NOT EXISTS (
    SELECT 1 FROM inegi.ageb_urbana g
    WHERE ST_Intersects(g.geom, d.geom)
)
GROUP BY 1;


-- 6) Vista para QGIS: tiendas y densidad por AGEB urbana
CREATE OR REPLACE VIEW inegi.v_abarrotes_ageb AS
SELECT g.gid,
       g.cvegeo,
       g.cve_mun,
       count(d.id)                                           AS tiendas,
       round((ST_Area(g.geom) / 1e6)::numeric, 3)            AS km2,
       round((count(d.id) / (ST_Area(g.geom) / 1e6))::numeric, 1)
                                                             AS tiendas_por_km2,
       g.geom
FROM inegi.ageb_urbana g
LEFT JOIN inegi.denue_abarrotes d
       ON ST_Intersects(g.geom, d.geom)
GROUP BY g.gid;

-- 7) Las 5 AGEB con más tiendas
SELECT cvegeo, cve_mun, tiendas, km2, tiendas_por_km2
FROM inegi.v_abarrotes_ageb
ORDER BY tiendas DESC
LIMIT 5;


-- 8) Vista materializada: guarda el resultado para QGIS
DROP MATERIALIZED VIEW IF EXISTS inegi.mv_abarrotes_ageb;

CREATE MATERIALIZED VIEW inegi.mv_abarrotes_ageb AS
SELECT * FROM inegi.v_abarrotes_ageb;

-- Índices: igual que en una tabla
CREATE UNIQUE INDEX mv_abarrotes_ageb_gid_idx  ON inegi.mv_abarrotes_ageb (gid);
CREATE INDEX        mv_abarrotes_ageb_geom_idx ON inegi.mv_abarrotes_ageb USING GIST (geom);

-- 9) Compara tiempos: corre cada una y mira el tiempo abajo en DBeaver
SELECT count(*) FROM inegi.v_abarrotes_ageb  WHERE tiendas > 0;
SELECT count(*) FROM inegi.mv_abarrotes_ageb WHERE tiendas > 0;

