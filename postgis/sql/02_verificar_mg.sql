SELECT f_table_name, f_geometry_column, srid, type
FROM geometry_columns
WHERE f_table_schema = 'inegi';

SELECT cvegeo, nomgeo, ROUND((ST_Area(geom) / 1e6)::numeric, 1) AS km2
FROM inegi.alcaldias
ORDER BY km2 DESC;

SELECT ROUND((SUM(ST_Area(geom)) / 1e6)::numeric, 1) AS km2_cdmx FROM inegi.alcaldias;

SELECT COUNT(*) AS total,
       COUNT(*) FILTER (WHERE NOT ST_IsValid(geom)) AS invalidas
FROM inegi.ageb_urbana;

SELECT tablename, indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'inegi';