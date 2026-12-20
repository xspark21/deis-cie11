import zipfile
from pathlib import Path
from urllib.request import urlretrieve

import polars as pl

VERSION = "2026-01"
URL = f"https://icdcdn.who.int/static/releasefiles/{VERSION}/mapping.zip"


def descargar(carpeta: Path) -> Path:
    """Tablas de paso entre la CIE-10 y la CIE-11 que publica la OMS."""
    destino = carpeta / f"oms-{VERSION}.zip"
    if not destino.exists():
        carpeta.mkdir(parents=True, exist_ok=True)
        tmp = destino.with_suffix(".tmp")  # si se interrumpe, no queda un zip a medias
        urlretrieve(URL, tmp)
        tmp.replace(destino)
    return destino


def leer(ruta: Path, archivo: str) -> pl.DataFrame:
    with zipfile.ZipFile(ruta) as z:
        return pl.read_csv(z.read(archivo), separator="\t", quote_char=None, infer_schema=False)


def paso(ruta: Path) -> pl.DataFrame:
    """Código y capítulo CIE-11 que la OMS asigna a cada bloque y categoría de la CIE-10."""
    filas = leer(ruta, "10To11MapToOneCategory.txt").filter(pl.col("10ClassKind") != "chapter")
    categoria = pl.col("10ClassKind") == "category"
    # J20 no es hoja si existen J20.0, J20.1…: contar ambas duplicaría el rango
    con_detalle = filas.filter(categoria & pl.col("icd10Code").str.contains(".", literal=True))["icd10Code"]
    es_padre = pl.col("icd10Code").is_in(con_detalle.str.slice(0, 3).unique().implode())
    return filas.select(
        cie10="icd10Code", codigo="icd11Code", capitulo="icd11Chapter", hoja=categoria & ~es_padre
    )


def codigos(ruta: Path) -> pl.DataFrame:
    """Todos los códigos de la CIE-11, con su título, URI y capítulo."""
    return (
        leer(ruta, "11To10MapToOneCategory.txt")
        .select(
            codigo="icd11Code",
            descripcion="icd11Title",
            uri="Linearization (release) URI",
            capitulo="icd11Chapter",
        )
        .filter(pl.col("codigo").str.len_chars() > 0)
        .with_columns(pl.col("descripcion").str.replace(r"^[-\s]+", ""))  # los guiones indican nivel
        .unique("codigo", maintain_order=True)
    )
