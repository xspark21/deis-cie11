from pathlib import Path

import polars as pl
import pytest

from src.glosas import contiene, rangos
from src.mapeo import codigo_unico, incluye, mapear, respaldo

PASO = pl.DataFrame(
    [
        ("J12-J18", "CB7Z", "12", False),
        ("J12.0", "CA40.10", "12", True),
        ("J18.9", "CA40.Z", "12", True),
        ("J00", "CA00", "12", True),
        ("J01", "CA01", "12", True),
        ("J06", "CA07.0", "12", False),
    ],
    schema=["cie10", "codigo", "capitulo", "hoja"],
    orient="row",
)
OMS = pl.DataFrame(
    [
        ("CA40", "Pneumonia", "uri/CA40", "12"),
        ("CA07.0", "Acute URI", "uri/CA07.0", "12"),
        ("12", "Respiratory", "uri/12", "12"),
    ],
    schema=["codigo", "descripcion", "uri", "capitulo"],
    orient="row",
)
NEUMONIA = (5, "Neumonía", "Neumonía (J12-J18)", False, False)
IRA = (10, "IRA alta", "IRA Alta (J00-J06)", False, False)


def construir(causas, decisiones=()):
    return mapear(
        pl.DataFrame(
            causas, schema=["IdCausa", "glosa", "glosa_origen", "es_total", "es_residual"], orient="row"
        ),
        pl.DataFrame(
            list(decisiones),
            schema={"IdCausa": pl.Int64, "codigo": pl.String, "precision": pl.String, "motivo": pl.String},
            orient="row",
        ),
        PASO,
        OMS,
    )


@pytest.mark.parametrize(
    ("glosa", "esperado"),
    [
        ("Neumonía (J12-J18)", [("J12", "J18")]),
        ("Por covid-19, virus identificado U07.1", [("U07.1", "U07.1")]),
        ("Arritmia grave (I44-I46.0, I46.9-I49)", [("I44", "I46.0"), ("I46.9", "I49")]),
        ("Otras (J22, J30-J39 e J60-J98)", [("J22", "J22"), ("J30", "J39"), ("J60", "J98")]),
        ("COVID-19", []),
    ],
)
def test_lee_los_rangos_de_la_glosa(glosa, esperado):
    assert rangos(glosa) == esperado


@pytest.mark.parametrize(
    ("rango", "cie10", "esperado"),
    [
        (("J12", "J18"), "J18.9", True),
        (("J12", "J18"), "J19", False),
        (("I44", "I46.0"), "I46.1", False),
        (("I46.9", "I49"), "I46.1", False),
        (("I10.X", "I10.X"), "I10", True),
    ],
)
def test_respeta_los_limites_del_rango(rango, cie10, esperado):
    assert contiene([rango], cie10) is esperado


def test_codigo_unico_solo_si_reune_todo_el_rango():
    assert codigo_unico(["RA01.0"]) == "RA01.0"
    assert codigo_unico(["CA40.10", "CA40.Z"]) == "CA40"
    assert codigo_unico(["CA00", "CA01"]) is None
    assert codigo_unico(["CA00", None]) is None
    assert codigo_unico([]) is None


def test_incluye_las_categorias_del_rango_sin_repetir():
    assert incluye(["CA42.Z", "CA42.Y&XN4NV", "CA41.0", None]) == "CA41, CA42"
    assert incluye(["1C41/1G40"]) == "1C41, 1G40"
    assert incluye([]) == "-"


def test_respaldo_solo_dentro_del_rango():
    assert respaldo("CA07.0", [("J00", "J06")], PASO) == "J06"
    assert respaldo("CB7Z", [("J12", "J18")], PASO) == "J12-J18"
    assert respaldo("CB7Z", [("J12", "J17")], PASO) == "-"
    assert respaldo("ZZ99", [("J00", "J06")], PASO) == "-"


def test_resuelve_con_la_oms_cuando_hay_un_solo_codigo():
    fila = construir([NEUMONIA]).row(0, named=True)
    assert (fila["codigo_cie11"], fila["origen"], fila["capitulo"]) == ("CA40", "OMS", "Sistema respiratorio")


def test_la_decision_manual_tiene_prioridad():
    fila = construir([IRA], [(10, "CA07.0", "Exacta", "motivo")]).row(0, named=True)
    assert (fila["codigo_cie11"], fila["origen"]) == ("CA07.0", "Manual")


def test_el_subtotal_toma_el_capitulo_del_rango():
    fila = construir([(2, "Total", "TOTAL (J00-J98)", True, False)]).row(0, named=True)
    assert (fila["codigo_cie11"], fila["capitulo"], fila["precision"]) == ("12", "-", "Agregada")


def test_los_valores_propios_no_llevan_capitulo():
    fila = construir([(21, "Demás", "OTRAS CAUSAS", True, True)], [(21, "NC", "Agregada", "motivo")]).row(
        0, named=True
    )
    assert (fila["codigo_cie11"], fila["capitulo"]) == ("NC", "-")


def test_la_uri_corresponde_al_codigo():
    filas = construir([NEUMONIA, (1, "Total", "TOTAL", True, False)], [(1, "OP00", "-", "motivo")])
    assert filas["uri"].to_list() == ["uri/CA40", "-"]


def test_sin_decision_muestra_los_candidatos():
    with pytest.raises(ValueError, match=r"IRA alta: CA00 \(1\), CA01 \(1\)"):
        construir([IRA])


def test_falla_con_un_codigo_que_no_existe():
    with pytest.raises(ValueError, match="ZZ99"):
        construir([IRA], [(10, "ZZ99", "Exacta", "motivo")])


def test_todas_las_lineas_de_los_registros_estan_en_la_tabla():
    raiz = Path(__file__).parents[1]
    registros = pl.read_csv(raiz / "docs" / "casos.csv")["IdCausa"]
    assert set(registros) == set(pl.read_csv(raiz / "causas" / "chile.csv")["IdCausa"])


def test_ninguna_categoria_se_cuenta_en_dos_causas():
    chile = pl.read_csv(Path(__file__).parents[1] / "causas" / "chile.csv")
    # las hospitalizaciones repiten las causas de las atenciones
    causas = chile.filter(~pl.col("es_total") & ~pl.col("glosa").str.starts_with("Hospitalizaciones"))
    lineas = [(c, rangos(g)) for c, g in causas.select("glosa", "glosa_origen").iter_rows()]
    for a, rango_a in lineas:
        for b, rango_b in lineas:
            if a != b:
                assert not any(contiene(rango_b, desde) for desde, _ in rango_a), f"{a} se cruza con {b}"


def test_cada_causa_aparece_una_vez():
    carpeta = Path(__file__).parents[1] / "causas"
    for archivo in ("chile.csv", "decisiones.csv"):
        assert pl.read_csv(carpeta / archivo)["IdCausa"].is_unique().all()
