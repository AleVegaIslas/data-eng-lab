import os
from pathlib import Path

import geopandas as gpd
from dotenv import load_dotenv
from sqlalchemy import URL, create_engine

# Lee usuario y contraseña del .env (nunca escritos en el código)
load_dotenv(Path(__file__).parent / ".env")

url = URL.create(
    "postgresql+psycopg",
    username=os.environ["POSTGRES_USER"],
    password=os.environ["POSTGRES_PASSWORD"],
    host="localhost",
    port=5432,
    database=os.environ["POSTGRES_DB"],
)
engine = create_engine(url)

gdf = gpd.read_postgis("SELECT nombre, geom FROM prueba_puntos", engine, geom_col="geom")
print(gdf)
print("CRS:", gdf.crs)

# Distancia en metros: primero se proyecta a EPSG:6372 (cónica de México)
puntos_m = gdf.to_crs(6372).geometry
print(f"Distancia Zócalo -> Ángel: {puntos_m.iloc[0].distance(puntos_m.iloc[1]):,.0f} m")