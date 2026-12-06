@echo off
REM Carga alcaldias y AGEB urbanas del Marco Geoestadistico (CDMX) a PostGIS.
REM Uso: abrir el OSGeo4W Shell y ejecutar  postgis\cargar_mg.cmd
REM Requisitos: Docker con PostGIS corriendo, esquema inegi creado y
REM             %APPDATA%\postgresql\pgpass.conf con la contrasena.
REM Nota: el .cpg del INEGI dice "ISO 88591" (mal escrito), por eso se
REM       fuerza el encoding con -oo ENCODING=ISO-8859-1.

REM Ir a la raiz del repo (carpeta padre de este script)
cd /d "%~dp0.."

set PG=PG:"host=localhost port=5432 dbname=geo user=alex"
set MG=data\raw\mg\09\conjunto_de_datos

echo Cargando alcaldias...
ogr2ogr -f PostgreSQL %PG% %MG%\09mun.shp -oo ENCODING=ISO-8859-1 ^
  -nln inegi.alcaldias -nlt PROMOTE_TO_MULTI -a_srs EPSG:6372 ^
  -lco GEOMETRY_NAME=geom -lco FID=gid -overwrite -progress
if errorlevel 1 goto error

echo Cargando AGEB urbanas...
ogr2ogr -f PostgreSQL %PG% %MG%\09a.shp -oo ENCODING=ISO-8859-1 ^
  -nln inegi.ageb_urbana -nlt PROMOTE_TO_MULTI -a_srs EPSG:6372 ^
  -lco GEOMETRY_NAME=geom -lco FID=gid -overwrite -progress
if errorlevel 1 goto error

echo Listo: inegi.alcaldias e inegi.ageb_urbana cargadas.
goto :eof

:error
echo ERROR: la carga fallo. Revisa el mensaje de arriba.
exit /b 1