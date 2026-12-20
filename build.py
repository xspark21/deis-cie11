from pathlib import Path

import polars as pl

from src import oms
from src.mapeo import mapear

ROOT = Path(__file__).parent


def main() -> None:
    print(":: OMS")
    zip_oms = oms.descargar(ROOT / "data")

    print(":: mapeo")
    causas = pl.read_csv(ROOT / "causas" / "chile.csv")
    decisiones = pl.read_csv(ROOT / "causas" / "decisiones.csv")
    tabla = mapear(causas, decisiones, oms.paso(zip_oms), oms.codigos(zip_oms))
    tabla.write_csv(ROOT / "causas.csv")

    lineas = tabla.filter(~pl.col("es_total"))
    de_oms = lineas.filter(pl.col("origen") == "OMS").height
    print(
        f"  {lineas.height} líneas con código, sin contar subtotales: "
        f"{de_oms} directo de las tablas de la OMS, {lineas.height - de_oms} por decisión manual"
    )

    distinto = tabla.filter((pl.col("categorias") > 0) & (2 * pl.col("en_capitulo") <= pl.col("categorias")))
    for fila in distinto.iter_rows(named=True):
        print(f"  revisar {fila['glosa']}: la OMS ubica la mayor parte del rango en otro capítulo")
    if distinto.is_empty():
        print("  sin avisos")


if __name__ == "__main__":
    main()
