# deis-cie11

El DEIS cuenta las atenciones de urgencia por línea de un formulario, como "IRA alta" o "Crisis hipertensiva", agrupadas según la CIE-10. Esta tabla le asigna a cada línea un código de la CIE-11, para comparar esas cifras con fuentes que ya la usan y seguir una misma serie desde 2019.

| Línea del formulario | CIE-10 | CIE-11 | Capítulo | Precisión |
|---|---|---|---|---|
| Neumonía | J12-J18 | `CA40` | Sistema respiratorio | Exacta |
| Accidente vascular encefálico | I60-I66, I67.8-I67.9, I69 | `8B20` | Sistema nervioso | Exacta |
| Influenza | J09-J11 | `1E32` | Infecciosas o parasitarias | Exacta |
| Crisis obstructiva bronquial | J40-J46 | `CA2Z` | Sistema respiratorio | Proxy |

La tabla completa está en [causas.csv](causas.csv), y el criterio de cada signación, sus resultados y sus límites en la [metodología](docs/metodologia.pdf). El capítulo coincide con las equivalencias de la OMS en las 19 causas elegidas a mano que se pueden comparar, aunque cabe clarar que las asignaciones son propias y están pendientes de revisión clínica.

## Uso

Se une a los registros del DEIS por el número de línea, `IdCausa`:

```python
import polars as pl

causas = pl.read_csv("causas.csv")
atenciones = registros.join(causas, on="IdCausa", how="left", validate="m:1")
```

El formulario mezcla causas, subtotales, hospitalizaciones y datos de gestión en la misma columna, por lo que hay que elegir las líneas antes de sumar; si no, sumarlas todas cuenta las mismas atenciones más de una vez.

## Funcionamiento

```mermaid
flowchart LR
    form[("Formulario del DEIS<br/>chile.csv")]:::fuente
    oms[("Tablas CIE-10 a CIE-11<br/>de la OMS")]:::fuente
    manual[("Códigos elegidos a mano<br/>decisiones.csv")]:::fuente

    form -->|"Neumonía (J12-J18)"| codigos["Código y capítulo CIE-11<br/>de cada categoría del rango"]:::paso
    oms --> codigos
    codigos --> decision{{"¿Tiene un código<br/>elegido a mano?"}}:::pregunta
    manual --> decision
    decision -->|no| unico{{"¿Todo el rango lleva<br/>al mismo código?"}}:::pregunta
    decision -->|sí| contraste["Contraste con el capítulo<br/>y el código de la OMS"]:::paso
    unico -->|sí| contraste
    unico -->|no| falta["Se interrumpe y muestra<br/>los códigos más frecuentes"]:::paso
    contraste --> tabla(["causas.csv"]):::fuente

    classDef fuente fill:#0b2a4a,stroke:#8b8377,color:#ffffff
    classDef paso fill:#1c2530,stroke:#8b8377,color:#ffffff
    classDef pregunta fill:#1c2530,stroke:#e6e0d5,color:#ffffff

```

Las tablas de la OMS se descargan al ejecutar `make causas`, y el motivo de cada código elegido a mano está en `causas/decisiones.csv`.

Si todo el rango lleva a un mismo código, este se asigna sin intervención, pero conviene revisarlo, ya que el rango puede ser más general que el nombre de la línea. Por ejemplo, "Crisis hipertensiva" usa I10, que en las tablas de la OMS
corresponde a hipertensión esencial, por lo que su código se eligió a mano.

Para usar otro formulario con rangos CIE-10 hay que reemplazar `chile.csv` y `decisiones.csv`, aunque hasta ahora solo
se ha probado con el del DEIS.

## Instalación

Requiere [uv](https://github.com/astral-sh/uv), make y [typst](https://typst.app).

```bash
make instalar
make todo
```

Las atenciones que cita la metodología ya están en `docs/casos.csv`, así que no hay que calcularlas. Para actualizarlas,
se descargan los archivos anuales del [DEIS](https://deis.minsal.cl/#datosabiertos) en `data/` y se ejecuta
`make casos`.

## Estructura

```bash
deis-cie11/
├── causas/
│   ├── chile.csv
│   └── decisiones.csv
├── docs/
│   ├── casos.csv
│   ├── metodologia.pdf
│   └── metodologia.typ
├── src/
│   ├── glosas.py
│   ├── mapeo.py
│   └── oms.py
├── tests/
├── build.py
├── casos.py
├── causas.csv
├── LICENSE
└── Makefile
```

## Fuentes

- Departamento de Estadísticas e Información de Salud (DEIS). *Atenciones de urgencia: datos abiertos*, 2019–2026.
  Ministerio de Salud de Chile. <https://deis.minsal.cl/#datosabiertos>
- International Classification of Diseases, Eleventh Revision (ICD-11), World Health Organization (WHO) 2019,
  <https://icd.who.int/browse11>. Licensed under the Creative Commons Attribution-NoDerivatives 3.0 IGO licence
  (CC BY-ND 3.0 IGO). Se usó la versión 2026-01 y sus tablas de equivalencia con la CIE-10.

## Licencia

El código está bajo licencia [MIT](LICENSE), que no cubre los datos. Los códigos y títulos de la CIE-11 son de la OMS y
las glosas y cifras provienen del DEIS. Las equivalencias son propias y no cuentan con el respaldo de la OMS.
