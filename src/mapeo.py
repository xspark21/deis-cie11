import polars as pl

from src.glosas import contiene, rangos, texto

GESTION = "OP00"
NO_CLASIFICADA = "NC"
PROPIOS = {GESTION, NO_CLASIFICADA}  # no existen en la CIE-11
CAPITULOS = {
    "01": "Infecciosas o parasitarias",
    "02": "Neoplasias",
    "03": "Sangre y órganos hematopoyéticos",
    "04": "Sistema inmunitario",
    "05": "Endocrinas, nutricionales o metabólicas",
    "06": "Trastornos mentales",
    "07": "Trastornos del sueño",
    "08": "Sistema nervioso",
    "09": "Sistema visual",
    "10": "Oído y apófisis mastoides",
    "11": "Sistema circulatorio",
    "12": "Sistema respiratorio",
    "13": "Sistema digestivo",
    "14": "Piel",
    "15": "Sistema musculoesquelético",
    "16": "Sistema genitourinario",
    "17": "Salud sexual",
    "18": "Embarazo, parto o puerperio",
    "19": "Período perinatal",
    "20": "Anomalías del desarrollo",
    "21": "Síntomas y signos",
    "22": "Traumatismos y envenenamientos",
    "23": "Causas externas",
    "24": "Factores que influyen en la salud",
    "25": "Propósitos especiales",
    "26": "Medicina tradicional",
}


def expandir(causas: pl.DataFrame, paso: pl.DataFrame) -> pl.DataFrame:
    """Una fila por causa y categoría CIE-10 de su rango, con el código que le da la OMS."""
    filas = [
        (fila["IdCausa"], *categoria)
        for fila in causas.iter_rows(named=True)
        if (r := rangos(fila["glosa_origen"]))
        for categoria in paso.filter("hoja").select("cie10", "codigo", "capitulo").iter_rows()
        if contiene(r, categoria[0])
    ]
    return pl.DataFrame(filas, schema=["IdCausa", "cie10", "codigo", "capitulo"], orient="row")


def codigo_unico(codigos: list[str | None]) -> str | None:
    """El código que reúne todo el rango, si existe: CA40.0 y CA40.1 dan CA40."""
    if None in codigos:  # la OMS deja algunas categorías sin código
        return None
    if len(set(codigos)) == 1:
        return codigos[0]
    categorias = {c.split(".")[0] for c in codigos}
    return categorias.pop() if len(categorias) == 1 else None


def incluye(codigos: list[str | None]) -> str:
    """Categorías de la CIE-11 que reúne el rango: CA42.0 y CA41.Z dan "CA41, CA42"."""
    # la OMS une con / dos enfermedades y con & un detalle, como el germen
    partes = [parte for c in codigos if c for parte in c.split("/")]
    return ", ".join(sorted({parte.split("&")[0].split(".")[0] for parte in partes})) or "-"


def respaldo(codigo: str, rango: list[tuple[str, str]], paso: pl.DataFrame) -> str:
    """Bloques del rango que la OMS lleva al mismo código o, si no hay, una categoría."""
    iguales = paso.filter(pl.col("codigo").is_in([codigo, f"{codigo}.Z"]))["cie10"].to_list()
    dentro = [c for c in iguales if all(contiene(rango, extremo) for extremo in c.split("-"))]
    if bloques := [c for c in dentro if "-" in c]:
        return ", ".join(bloques)
    # la menos subdividida y, entre iguales, la última, donde la CIE-10 deja lo no especificado
    return max(dentro, key=lambda c: ("." not in c, c), default="-")


def frecuentes(valores: pl.Series) -> list[tuple[str, int]]:
    cuenta = valores.value_counts(name="n").sort(["n", valores.name], descending=[True, False])
    return cuenta.rows()


def mapear(
    causas: pl.DataFrame, decisiones: pl.DataFrame, paso: pl.DataFrame, oms: pl.DataFrame
) -> pl.DataFrame:
    """Código CIE-11 de cada causa: el calculado con las tablas de la OMS o el elegido a mano."""
    manual = {d["IdCausa"]: d for d in decisiones.iter_rows(named=True)}
    titulos = {o["codigo"]: o for o in oms.iter_rows(named=True)}
    detalle = expandir(causas, paso)

    if sobran := sorted(set(manual) - set(causas["IdCausa"])):
        raise ValueError(f"decisiones sin causa: {sobran}")

    filas, faltan = [], []
    for causa in causas.iter_rows(named=True):
        rango = detalle.filter(pl.col("IdCausa") == causa["IdCausa"])
        capitulos = frecuentes(rango["capitulo"])
        decision = manual.get(causa["IdCausa"])

        if decision:
            codigo, precision, motivo = decision["codigo"], decision["precision"], decision["motivo"]
        elif causa["es_total"]:
            codigo, precision = (capitulos[0][0] if capitulos else None), "Agregada"
            motivo = "Capítulo donde la OMS ubica la mayor parte del rango"
        else:
            codigo, precision = codigo_unico(rango["codigo"].to_list()), "Exacta"
            motivo = "Todo el rango lleva a este código en las tablas de la OMS"

        if codigo is None:
            candidatos = (
                ", ".join(f"{c} ({n})" for c, n in frecuentes(rango["codigo"])[:5]) or "sin rango CIE-10"
            )
            faltan.append(f"  {causa['IdCausa']} {causa['glosa']}: {candidatos}")
            continue
        if codigo not in titulos and codigo not in PROPIOS:
            raise ValueError(f"{causa['glosa']}: {codigo} no está en la CIE-11")

        # los subtotales siguen los grupos de la CIE-10, por eso no llevan capítulo
        es_causa = codigo not in PROPIOS and not causa["es_total"]
        capitulo = titulos[codigo]["capitulo"] if es_causa else None
        filas.append(
            {
                "IdCausa": causa["IdCausa"],
                "glosa": causa["glosa"],
                "cie10": texto(rangos(causa["glosa_origen"])),
                "codigo_cie11": codigo,
                "descripcion_cie11": titulos[codigo]["descripcion"] if es_causa else "-",
                "uri": titulos[codigo]["uri"] if codigo in titulos else "-",
                "capitulo": CAPITULOS[capitulo] if es_causa else "-",
                "es_total": causa["es_total"],
                "es_residual": causa["es_residual"],
                "precision": precision,
                "origen": "Manual" if decision else "OMS",
                "categorias": rango.height,
                "incluye": incluye(rango["codigo"].to_list()) if es_causa else "-",
                "respaldo": respaldo(codigo, rangos(causa["glosa_origen"]), paso) if es_causa else "-",
                "en_capitulo": dict(capitulos).get(capitulo, 0) if es_causa else None,
                "motivo": motivo,
            }
        )
    if faltan:
        raise ValueError(
            "causas por decidir, con los códigos más frecuentes de su rango:\n" + "\n".join(faltan)
        )
    return pl.DataFrame(filas, infer_schema_length=None)
