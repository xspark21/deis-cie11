import re

CODIGO = r"[A-Z]\d\d(?:\.[\dX])?"
RANGO = re.compile(rf"\b({CODIGO})(?:\s*-\s*({CODIGO}))?")


def rangos(glosa: str) -> list[tuple[str, str]]:
    """Rangos CIE-10 escritos en la glosa: "Neumonía (J12-J18)" da [("J12", "J18")]."""
    return [(a, b or a) for a, b in RANGO.findall(glosa)]


def contiene(rangos: list[tuple[str, str]], cie10: str) -> bool:
    for desde, hasta in rangos:
        desde, hasta = desde.removesuffix(".X"), hasta.removesuffix(".X")  # I10.X es I10 sin subdivisión
        if desde <= cie10 <= hasta or cie10.startswith(hasta):  # J18 incluye J18.9
            return True
    return False


def texto(rangos: list[tuple[str, str]]) -> str:
    return ", ".join(a if a == b else f"{a}-{b}" for a, b in rangos) or "-"
