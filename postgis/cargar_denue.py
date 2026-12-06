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

# 3) Subir la tabla sin geometría (se reemplaza si ya existe: idempotente)
df.to_sql("denue_abarrotes", engine, schema="inegi",
          if_exists="replace", index=False, chunksize=5000)

# 4) Crear la geometría dentro de PostGIS: 4326 -> 6372
with engine.begin() as con:
    con.execute(text("ALTER TABLE inegi.denue_abarrotes ADD PRIMARY KEY (id)"))
    con.execute(text("ALTER TABLE inegi.denue_abarrotes "
                     "ADD COLUMN geom geometry(Point, 6372)"))
    con.execute(text("""
        UPDATE inegi.denue_abarrotes
        SET geom = ST_Transform(
                     ST_SetSRID(ST_MakePoint(longitud, latitud), 4326), 6372)
        WHERE longitud IS NOT NULL AND latitud IS NOT NULL
    """))
    con.execute(text("CREATE INDEX denue_abarrotes_geom_idx "
                     "ON inegi.denue_abarrotes USING GIST (geom)"))
    n = con.execute(text("SELECT count(geom) FROM inegi.denue_abarrotes")).scalar()
print(f"Puntos con geometría en 6372: {n:,}")