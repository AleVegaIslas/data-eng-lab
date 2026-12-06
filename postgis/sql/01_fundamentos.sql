
-- predigo: geometry
SELECT nombre, ST_SRID(geom), ST_X(geom) AS lon, ST_Y(geom) AS lat
FROM prueba_puntos;



-- predigo:  en 4326 da en grados en los otros dos e lo ue pasa primero en uno transforma primero y despues mide y en el tro mide y despues trasforma
SELECT
  ST_Distance(a.geom, b.geom)                                   AS en_4326,
  ST_Distance(a.geom::geography, b.geom::geography)             AS con_geography,
  ST_Distance(ST_Transform(a.geom, 6372), ST_Transform(b.geom, 6372)) AS en_6372
FROM prueba_puntos a
JOIN prueba_puntos b ON a.id < b.id;


-- predigo: en 4326 hace el circulo engrados no en metro
SELECT
  ST_Area(ST_Buffer(geom::geography, 1000))       AS area_geography,
  ST_Area(ST_Buffer(geom, 1000))                  AS area_4326
FROM prueba_puntos
WHERE nombre = 'Zócalo';


-- predigo: la reparacion es generar  poligons sin la interseccion
SELECT
  ST_IsValid(g)                   AS es_valido,
  ST_IsValidReason(g)             AS razon,
  ST_AsText(ST_MakeValid(g))      AS reparado
FROM (SELECT 'POLYGON((0 0, 2 2, 2 0, 0 2, 0 0))'::geometry AS g) t;


-- predigo: el primero vive en un geoide y el segundo en un mapa
SELECT srid, auth_name, LEFT(srtext, 80) AS inicio_definicion
FROM spatial_ref_sys
WHERE srid IN (4326, 6372);

CREATE SCHEMA inegi;




