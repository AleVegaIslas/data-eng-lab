# Descarga y descomprime los datos del Modulo 1 (Curso 1: PostGIS)
# Uso, desde la raiz del repo:  .\postgis\descargar_datos.ps1
# Los datos quedan en data/raw/, que esta en .gitignore y nunca se sube.

$ErrorActionPreference = 'Stop'                      # si algo falla, detente
$raiz = Split-Path $PSScriptRoot -Parent             # carpeta data-eng-lab
$raw  = Join-Path $raiz 'data\raw'

$descargas = @(
    @{  # Marco Geoestadistico, Encuesta Intercensal 2025 - Ciudad de Mexico (EPSG:6372)
        url     = 'https://www.inegi.org.mx/contenidos/productos/prod_serv/contenidos/espanol/bvinegi/productos/geografia/marcogeo/794551196649/09_ciudaddemexico.zip'
        zip     = 'mg\09_ciudaddemexico.zip'
        destino = 'mg\09'
    },
    @{  # DENUE 11/2026 - Comercio al por menor: tiendas de abarrotes (46111), todo el pais (EPSG:4326, latin-1)
        url     = 'https://www.inegi.org.mx/contenidos/masiva/denue/denue_00_46111_csv.zip'
        zip     = 'denue\denue_00_46111_csv.zip'
        destino = 'denue\46111'
    }
)

foreach ($d in $descargas) {
    $zip     = Join-Path $raw $d.zip
    $destino = Join-Path $raw $d.destino
    New-Item -ItemType Directory -Force (Split-Path $zip) | Out-Null

    if (Test-Path $zip) {
        Write-Host "Ya existe, no se descarga: $($d.zip)"
    } else {
        Write-Host "Descargando $($d.zip) ..."
        curl.exe -L --fail -o $zip $d.url
    }

    if (Test-Path $destino) {
        Write-Host "Ya descomprimido: $($d.destino)"
    } else {
        Write-Host "Descomprimiendo en $($d.destino) ..."
        Expand-Archive $zip $destino
    }
}
Write-Host "Listo. Datos en $raw"