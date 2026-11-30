from pathlib import Path
import pandas as pd

RUTA_CSV = Path(r"C:\Users\ALEMY\data-eng-lab\data\raw\denue\46111\conjunto_de_datos\denue_inegi_46111_.csv")

# 1. ¿Qué encoding tiene? Probamos UTF-8 y, si falla, latin-1
for enc in ("utf-8", "latin-1"):
    try:
        muestra = pd.read_csv(RUTA_CSV, nrows=5, encoding=enc)
        print(f"Encoding que funcionó: {enc}")
        break
    except UnicodeDecodeError:
        print(f"{enc} falló")

# 2. ¿Qué columnas tiene?
print(muestra.columns.tolist())

# 3. Lee todo y cuenta por entidad
df = pd.read_csv(RUTA_CSV, encoding=enc, low_memory=False)
print(f"Filas en todo el país: {len(df):,}")
print(df["CVE_ENT"].value_counts().sort_index().head(10))
print(f"Filas en CDMX (CVE_ENT = 9): {(df['CVE_ENT'] == 9).sum():,}")
print(df.loc[df["CVE_ENT"] == 9, ["NOM_ESTAB", "NOMBRE_ACT", "LATITUD", "LONGITUD"]].head())