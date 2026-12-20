import sys
from pathlib import Path

import polars as pl

ROOT = Path(__file__).parent
AÑOS = range(2019, 2026)  # el período del informe


def contar(csv: Path) -> pl.DataFrame:
    # el DEIS publica en latin-1 y con comillas sin cerrar
    registros = pl.scan_csv(csv, separator=";", encoding="utf8-lossy", quote_char=None, infer_schema=False)
    return (
        registros.group_by(pl.col("IdCausa").cast(pl.Int64))
        .agg(casos=pl.col("Total").cast(pl.Int64).sum())
        .collect(engine="streaming")
    )


def main() -> None:
    # los CSV pesan 8 GB: se puede indicar otra carpeta para no copiarlos
    carpeta = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "data"
    archivos = [carpeta / f"AtencionesUrgencia{año}.csv" for año in AÑOS]
    if faltan := [a.name for a in archivos if not a.exists()]:
        raise FileNotFoundError(f"faltan en {carpeta}: {', '.join(faltan)}")

    partes = []
    for csv in archivos:
        print(f"  {csv.name}")
        partes.append(contar(csv))
    pl.concat(partes).group_by("IdCausa").sum().sort("IdCausa").write_csv(ROOT / "docs" / "casos.csv")


if __name__ == "__main__":
    main()
