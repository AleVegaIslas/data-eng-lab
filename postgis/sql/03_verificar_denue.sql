-- 1) ¿Qué tipo de geometría y qué SRID tiene la columna?
SELECT GeometryType(geom) AS tipo, ST_SRID(geom) AS srid, count(*)
FROM inegi.denue_abarrotes
GROUP BY 1, 2;

-- 2) ¿Cuántas tiendas quedan FUERA de todas las alcaldías?
SELECT count(*) AS fuera_de_cdmx
FROM inegi.denue_abarrotes d
WHERE NOT EXISTS (
    SELECT 1 FROM inegi.alcaldias a
    WHERE ST_Intersects(a.geom, d.geom)
);

-- 3) ¿La alcaldía que dice el DENUE coincide con la alcaldía donde
--    realmente cae el punto?
SELECT d.cve_mun AS cve_mun_denue,
       a.cve_mun AS cve_mun_espacial,
       count(*)
FROM inegi.denue_abarrotes d
JOIN inegi.alcaldias a ON ST_Intersects(a.geom, d.geom)
WHERE d.cve_mun <> a.cve_mun
GROUP BY 1, 2
ORDER BY 3 DESC;