"""Lab 1.3B: carga del DENUE 46111 (abarrotes) de CDMX a PostGIS."""
from pathlib import Path
import os

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

RAIZ = Path(__file__).resolve().parent.parent
CSV = RAIZ / "data/raw/denue/46111/conjunto_de_datos/denue_inegi_46111_.csv"
load_dotenv(Path(__file__).parent / ".env")

engine = create_engine(URL.create(
    "postgresql+psycopg",
    username=os.environ["POSTGRES_USER"],
    password=os.environ["POSTGRES_PASSWORD"],
    host="localhost", port=5432,
    database=os.environ["POSTGRES_DB"],
))

COLUMNAS = ["ID", "CLEE", "NOM_ESTAB", "NOMBRE_ACT", "PER_OCU", "COD_POSTAL",
            "CVE_ENT", "CVE_MUN", "MUNICIPIO", "CVE_LOC", "CVE_AGEB", "CVE_MZA",
            "LATITUD", "LONGITUD", "FECHA_ALTA"]

# 1) Leer: todo como texto (claves con ceros a la izquierda) y en latin-1
df = pd.read_csv(CSV, encoding="latin-1", dtype=str, usecols=COLUMNAS)
print(f"Filas en el país: {len(df):,}")

# 2) Filtrar CDMX y convertir las coordenadas a número
df = df[df["CVE_ENT"] == "09"].copy()
df["LATITUD"] = pd.to_numeric(df["LATITUD"], errors="coerce")
df["LONGITUD"] = pd.to_numeric(df["LONGITUD"], errors="coerce")
df.columns = df.columns.str.lower()   # en PostgreSQL, nombres en minúsculas
print(f"Filas CDMX: {len(df):,}  | sin coordenadas: {df['latitud'].isna().sum()}")

# 3) Subir a una tabla de staging: nada depende de ella, así que se puede reemplazar
df.to_sql("stg_denue_abarrotes", engine, schema="inegi",
          if_exists="replace", index=False, chunksize=5000)

# 4) De staging a la tabla final, en UNA transacción (si falla, no se pierde nada)
with engine.begin() as con:
    # La primera vez crea la tabla; después ya existe y no la toca
    con.execute(text("""
        CREATE TABLE IF NOT EXISTS inegi.denue_abarrotes (
            id text PRIMARY KEY,
            clee text, nom_estab text, nombre_act text, per_ocu text,
            cod_postal text, cve_ent text, cve_mun text, municipio text,
            cve_loc text, cve_ageb text, cve_mza text,
            latitud double precision, longitud double precision,
            fecha_alta text,
            geom geometry(Point, 6372)
        )"""))
    con.execute(text("CREATE INDEX IF NOT EXISTS denue_abarrotes_geom_idx "
                     "ON inegi.denue_abarrotes USING GIST (geom)"))

    # Vaciar SIN borrar: las vistas que dependen de la tabla sobreviven
    con.execute(text("TRUNCATE inegi.denue_abarrotes"))
    con.execute(text("""
        INSERT INTO inegi.denue_abarrotes
        SELECT id, clee, nom_estab, nombre_act, per_ocu, cod_postal,
               cve_ent, cve_mun, municipio, cve_loc, cve_ageb, cve_mza,
               latitud, longitud, fecha_alta,
               ST_Transform(ST_SetSRID(ST_MakePoint(longitud, latitud), 4326), 6372)
        FROM inegi.stg_denue_abarrotes
        WHERE longitud IS NOT NULL AND latitud IS NOT NULL
    """))
    con.execute(text("DROP TABLE inegi.stg_denue_abarrotes"))

    # Refrescar la vista materializada, si ya existe
    if con.execute(text("SELECT to_regclass('inegi.mv_abarrotes_ageb')")).scalar():
        con.execute(text("REFRESH MATERIALIZED VIEW inegi.mv_abarrotes_ageb"))

    n = con.execute(text("SELECT count(geom) FROM inegi.denue_abarrotes")).scalar()
print(f"Puntos con geometría en 6372: {n:,}")