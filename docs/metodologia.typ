#import "@preview/cetz:0.4.2"

#let casos-deis = csv("casos.csv").slice(1).to-dict()
#let causas = csv("../causas.csv", row-type: dictionary).map(f => f + (casos: casos-deis.at(f.IdCausa)))
#let version = toml("../pyproject.toml").project.version

#let linea(i) = causas.find(f => f.IdCausa == str(i))
#let casos(i) = int(linea(i).casos)
#let detalle = causas.filter(f => f.precision in ("Exacta", "Proxy") and not f.IdCausa in ("32", "33"))
#let nivel(p) = detalle.filter(f => f.precision == p)
#let suma(fs) = fs.map(f => int(f.casos)).sum()
#let elegidas = detalle.filter(f => f.origen == "Manual")
#let con-rango = elegidas.filter(f => int(f.categorias) > 0)
#let coinciden = con-rango.filter(f => 2 * int(f.en_capitulo) > int(f.categorias))
#let repartidas = con-rango.filter(f => f.en_capitulo != f.categorias)
#let respaldadas = elegidas.filter(f => f.respaldo != "-")
#let miles(n) = {
  let s = str(n)
  let grupos = ()
  while s.len() > 3 { grupos.insert(0, s.slice(-3)); s = s.slice(0, -3) }
  (s, ..grupos).join(".")
}
#let dec(x) = {
  let s = str(calc.round(float(x), digits: 1))
  if not s.contains(".") { s += ".0" }
  s.replace(".", ",")
}
#let pct(a, b) = dec(100 * a / b) + "\u{a0}%"
#let mill(n) = dec(n / 1e6) + "\u{a0}millones"

#let capitulo(c) = detalle.filter(f => f.capitulo == c)
#let cambio(antes, despues) = {
  let x = 100 * (despues - antes) / antes
  (if x < -0.05 { "−" } else if x > 0.05 { "+" } else { "" }) + dec(calc.abs(x)) + "\u{a0}%"
}

#let oscuro = luma(40)
#let medio = luma(115)
#let claro = luma(225)

#set document(title: "Causas de urgencia del DEIS en CIE-11", author: "Augusto Plaza")
#set page(
  paper: "a4",
  margin: (x: 3cm, top: 3cm, bottom: 2.8cm),
  header: context if counter(page).get().first() > 1 {
    set text(9pt, fill: medio)
    [Causas de urgencia del DEIS en CIE-11 #h(1fr) #counter(page).display()]
  },
)
#set text(font: "Libertinus Serif", size: 11pt, fill: oscuro, lang: "es", region: "cl")
#set par(justify: true, leading: 0.88em, spacing: 1.5em)
#set heading(numbering: "1.1")
#show heading: set par(justify: false)
#show heading: set text(fill: oscuro)
#show heading.where(level: 1): set text(15pt)
#show heading.where(level: 1): set block(above: 2.6em, below: 1.3em)
#show heading.where(level: 2): set text(12pt)
#show heading.where(level: 2): set block(above: 2.2em, below: 1.2em)
#show raw: set text(size: 0.92em)
#show link: set text(fill: oscuro)
#show figure: set block(above: 2.6em, below: 2.6em)
#show figure.where(kind: table): set figure.caption(position: top)
#show figure.caption: it => align(left, text(9.5pt)[*#it.supplement #context it.counter.display(it.numbering).* #it.body])
#set table(stroke: none, inset: (x: 6pt, y: 5.5pt))
#show table: set text(9.2pt, number-width: "tabular")
#show table: set par(justify: false, leading: 0.6em)

#let tabla(columnas, alineacion, encabezado, cuerpo) = table(
  columns: columnas,
  align: alineacion,
  table.hline(stroke: 0.9pt + oscuro),
  table.header(..encabezado.map(c => strong(c))),
  table.hline(stroke: 0.4pt + oscuro),
  ..cuerpo.flatten(),
  table.hline(stroke: 0.9pt + oscuro),
)

#let alto-caja = 0.62
#let caja(x, y, ancho, cuerpo, fondo: white, letra: oscuro, borde: medio) = {
  import cetz.draw: *
  rect((x, y - alto-caja / 2), (x + ancho, y + alto-caja / 2), fill: fondo, stroke: 0.5pt + borde, radius: 0.05)
  content((x + 0.18, y), anchor: "west", text(fill: letra, cuerpo))
}
#let rama(x1, y1, x2, y2) = {
  let codo = (x1 + x2) / 2
  cetz.draw.line((x1, y1), (codo, y1), (codo, y2), (x2, y2), stroke: 0.5pt + medio)
}

#align(center)[
  #v(0.6cm)
  #text(22pt, weight: "bold", fill: oscuro)[Causas de urgencia del DEIS en CIE-11]
  #v(0.15cm)
  #text(13pt, style: "italic")[Metodología de asignación, 2019–2025]
  #v(0.35cm)
  Augusto Plaza \
  #text(9.5pt, fill: medio)[Versión #version, diciembre de 2026 · #link("https://github.com/xspark21/deis-cie11")]
  #v(0.7cm)
]

#block(inset: (x: 1cm))[
  #set text(10.2pt)
  El DEIS publica las atenciones de urgencia según la línea del formulario en que se contaron, por ejemplo "IRA alta" o "Crisis hipertensiva". En este trabajo se asignó a cada una de las #detalle.len() causas del formulario un código de la CIE-11, la clasificación vigente de la Organización Mundial de la Salud (OMS), y se aplicó el mismo criterio a los #mill(casos(1)) de atenciones registradas entre 2019 y 2025. En #nivel("Exacta").len() causas, que reúnen el #pct(suma(nivel("Exacta")), suma(detalle)) de las atenciones con detalle, el código nombra lo mismo que el formulario, y en las otras #nivel("Proxy").len() es el más cercano disponible. Como la CIE-11 ubica el accidente vascular encefálico en el sistema nervioso y la influenza entre las enfermedades infecciosas, el grupo circulatorio disminuye un #pct(casos(14), casos(12)) y el respiratorio un #pct(casos(4), casos(2)) respecto de los totales que publica el DEIS. Al contrastar los códigos elegidos por criterio propio con las equivalencias que publica la OMS, el capítulo coincide en las #coinciden.len() causas que se pueden comparar, aunque las asignaciones son propias y no han pasado aún por una revisión clínica.
]
#v(0.4cm)

= Introducción

El DEIS registra las atenciones de urgencia por línea de un formulario, sin un diagnóstico codificado, y como esas líneas siguen los grupos de la CIE-10, resulta difícil compararlas con fuentes que ya usan la CIE-11. Algunas enfermedades cambiaron de capítulo entre ambas versiones, como el accidente vascular encefálico (ACV), que se contaba entre las circulatorias y ahora forma parte de las del sistema nervioso.

Una forma de abordarlo es traducir cada línea a un código de la CIE-11 y usar el capítulo que le asigna la OMS en todos los registros, desde 2019, en lugar de cambiar de clasificación a partir de cierto año. Así, si las atenciones por ACV aumentan o disminuyen entre un año y otro, la diferencia se puede atribuir a los datos y no a la forma de clasificarlos. Este informe expone cómo se eligieron los códigos, qué tan bien representan a cada causa y cuánto cambian las cifras al usarlos.

= Datos

Los registros son los que publica el DEIS para 2019–2025, donde cada fila contiene el número de atenciones de un establecimiento, en un día y por una línea del formulario. Son conteos de atenciones y no de personas, y corresponden a la totalidad de los registros publicados, por lo que los resultados son descriptivos.

En el formulario conviven causas, subtotales, hospitalizaciones y datos de gestión, por lo que el análisis se limita a las #detalle.len() causas de atención, que suman #mill(suma(detalle)). Las demás atenciones, #mill(casos(21)), están en la línea "Total demás causas" y equivalen al #pct(casos(21), casos(1)) del total, pero el DEIS no informa a qué corresponden y quedan sin capítulo. El formulario, además, fue creciendo durante el período, ya que las líneas de COVID-19 aparecen en 2020 y la de quemaduras en diciembre de 2025, mientras que las de salud mental, que hasta noviembre de 2020 registraban como máximo 25 establecimientos al mes, se generalizan en diciembre de ese año. Los registros de 2019 incluyen también una serie que el DEIS publicó dos veces y que aquí se conserva, por lo que sus cifras son levemente mayores que las de la base `emergency-care`, donde se elimina.

Los códigos y sus títulos provienen de la CIE-11 para estadísticas de mortalidad y morbilidad, en su versión 2026-01. La OMS publica junto a ella unas tablas de equivalencia, que indican a qué código de la CIE-11 corresponde cada categoría de la CIE-10 y que aquí se usan para contrastar las asignaciones.

= Método de asignación

Cada causa se identifica por su número de línea, `IdCausa`, porque la redacción cambia de un año a otro mientras que el número conserva su significado. Para elegir el código se comparó el texto de la línea, que aquí se llama glosa, y su rango CIE-10 con los títulos de la CIE-11, dando prioridad a la glosa y usando el rango para saber qué enfermedades abarca.

Muchas veces el formulario no informa un detalle que la CIE-11 sí pide, como el sitio o el agente de una infección. Usar el grupo completo tampoco es posible de forma directa, ya que los grupos de la CIE-11, como el de los trastornos del humor, no tienen un código propio. Para esas situaciones la OMS incluye al final de cada grupo un código terminado en Z, que significa sin especificar y que lo representa entero, como se ve en la @arbol con los trastornos del humor. Si el formulario dijera que son depresivos correspondería `6A7Z`, pero como solo dice que son del humor se sube un nivel y se usa `6A8Z`, que abarca también los bipolares. En total, #detalle.filter(f => f.codigo_cie11.ends-with("Z")).len() de las #detalle.len() causas tienen un código de este tipo.

#figure(
  {
    set text(8.6pt)
    set par(justify: false, leading: 0.45em)
    cetz.canvas({
      let grupo(y, nombre, codigos) = {
        rama(3.5, -2.8, 4.3, y)
        for (i, (codigo, titulo)) in codigos.enumerate() {
          let hoja = y + (1 - i) * 0.8
          rama(8.1, y, 8.9, hoja)
          caja(8.9, hoja, 6, [#raw(codigo) #h(0.3em) #titulo])
        }
        caja(4.3, y, 3.8, nombre, fondo: claro)
      }
      grupo(0, [Bipolares], (("6A60", [Tipo I]), ("6A61", [Tipo II]), ("6A6Z", [Bipolar, sin especificar])))
      grupo(-2.8, [Depresivos], (("6A70", [Episodio único]), ("6A71", [Recurrente]), ("6A7Z", [Depresivo, sin especificar])))
      rama(3.5, -2.8, 4.3, -4.7)
      caja(4.3, -4.7, 10.6, [#raw("6A8Z") #h(0.3em) *Trastorno del humor, sin especificar*], fondo: oscuro, letra: white, borde: oscuro)
      caja(0, -2.8, 3.5, [*Trastornos del humor*], fondo: claro)
    })
  },
  kind: image,
  caption: [Parte del grupo de trastornos del humor en la CIE-11. En gris claro, los grupos, que no tienen código; en gris oscuro, el código que se usó.],
) <arbol>

El mismo recurso sirve cuando una línea reúne varias enfermedades. La bronquitis y la bronquiolitis agudas tienen códigos distintos tanto en la CIE-10 como en la CIE-11, pero el formulario las cuenta juntas y el DEIS publica una sola cifra, por lo que no es posible saber cuántas atenciones corresponden a cada una. Como se ve en la @juntas, separarlas exigiría inventar una proporción, y elegir una de las dos le atribuiría las atenciones de la otra. Se usó entonces #raw(linea(3).codigo_cie11), el código del grupo que contiene a ambas. Por el mismo motivo "Crisis obstructiva bronquial", que incluye asma, enfisema y enfermedad pulmonar obstructiva crónica (EPOC), no lleva el código del asma.

Cabe aclarar que estos códigos pueden abarcar enfermedades que el formulario cuenta en otra parte. Al grupo de `CA4Z` pertenecen también la neumonía, que tiene su propia línea, y la infección respiratoria baja sin especificar, J22, que está en "Otra causa respiratoria", por lo que las atenciones con ese código son solo las de bronquitis y bronquiolitis y no el total de infecciones pulmonares. Algo similar pasa con las bronquiectasias, J47, que son parte de `CA2Z` pero no de la crisis obstructiva, y con los códigos más amplios, como `6E8Z`, `CB7Z` y `PL2Z`, usados para los trastornos neuróticos y las otras causas respiratorias y externas. Por este motivo la tabla publicada tiene una columna, `incluye`, con las categorías de la CIE-11 a las que la OMS lleva el rango de cada línea, que en bronquitis y bronquiolitis son `CA41` y `CA42`.

#figure(
  {
    set text(8.6pt)
    set par(justify: false, leading: 0.45em)
    cetz.canvas({
      for (x, titulo) in ((0, [Formulario]), (4.35, [CIE-10]), (7.75, [CIE-11]), (11.3, [Tabla publicada])) {
        cetz.draw.content((x, 1.35), anchor: "base-west", text(fill: medio, titulo))
      }
      for (y, cie10, cie11, nombre) in ((0.5, "J20", "CA42", [Bronquitis]), (-0.5, "J21", "CA41", [Bronquiolitis])) {
        rama(3.75, 0, 4.35, y)
        rama(7.15, y, 7.75, y)
        rama(10.7, y, 11.3, 0)
        caja(4.35, y, 2.8, [#raw(cie10) #h(0.3em) #nombre])
        caja(7.75, y, 2.95, [#raw(cie11) #h(0.3em) #nombre])
      }
      caja(0, 0, 3.75, [*Bronquitis/bronquiolitis*], fondo: claro)
      caja(11.3, alto-caja / 2, 3.7, [#raw(linea(3).codigo_cie11) #h(0.2em) Infección pulmonar], fondo: oscuro, letra: white, borde: oscuro)
      caja(11.3, -alto-caja / 2, 3.7, [Incluye #raw(linea(3).incluye)], borde: oscuro)
      cetz.draw.content((0, -0.65), anchor: "west", text(fill: medio)[#miles(casos(3)) atenciones])
    })
  },
  kind: image,
  caption: [Una línea que reúne dos enfermedades. El formulario entrega una sola cifra, que se asigna al código del grupo, y la tabla indica cuáles de sus enfermedades incluye. La neumonía y J22 son del mismo grupo, pero se cuentan en otras líneas.],
) <juntas>

Como no todas las líneas tienen un equivalente, se registró además la precisión de cada asignación. Se considera _exacta_ cuando el código nombra la misma enfermedad que la glosa, aunque falte un detalle que el formulario no informa, como el virus de la influenza o el tipo de ACV. Es _proxy_ cuando nombra algo más amplio o más estrecho, como ocurre con la bronquitis y la bronquiolitis, o con las quemaduras, cuyo código incluye también la exposición al frío. La precisión se refiere al nombre de la causa, y la amplitud de su rango se revisa aparte, en la validación. Los subtotales, que no son una causa, llevan el número de su capítulo, salvo "Total demás causas", que reúne lo que no está en otra línea y no corresponde a ninguno, por lo que se marca con `NC`, de no clasificada. Tanto ese valor como `OP00`, que llevan las filas de gestión, son propios y no existen en la CIE-11, de modo que esas filas se pueden apartar.

En neumonía y en las dos líneas de COVID-19 no hubo que elegir, ya que todo su rango lleva a un mismo código en las tablas de la OMS. En las demás, un rango como el de IRA alta se reparte en muchos códigos distintos y la elección depende de un criterio. En la @decisiones están las que admitían más de una opción, con el que se descartó y el motivo. La asignación de todas las causas de atención se encuentra en el anexo, donde la última columna indica la parte del rango CIE-10 que la OMS lleva al mismo código.

#let decision(i, alternativa, motivo) = (
  linea(i).glosa, [#raw(linea(i).codigo_cie11) #emph(linea(i).descripcion_cie11)], raw(alternativa), motivo,
)
#figure(
  {
    set table(inset: (x: 4pt, y: 3.2pt))
    show table: set text(8.6pt)
    tabla(
    (1.15fr, 1.75fr, auto, 1.75fr), (left, left, left, left),
    ([Causa], [Código asignado], [Descartado], [Motivo]),
    (
      decision(10, "CA00", [`CA00` es solo el resfrío común; J00-J06 incluye sinusitis, faringitis y amigdalitis]),
      decision(11, "CA23", [`CA23` es solo asma; J40-J46 incluye bronquitis crónica, enfisema y EPOC]),
      decision(6, "CA4Z", [`CA4Z` es solo infecciones; el rango incluye causas no infecciosas]),
      decision(3, "CA42", [`CA42` es solo la bronquitis; la bronquiolitis es `CA41`]),
      decision(4, "1E30", [El formulario no informa el virus; `1E30` exige identificarlo]),
      decision(29, "1A0Z", [`1A0Z` supone origen bacteriano; el formulario no informa el agente]),
      decision(15, "BA00", [`BA00` es la hipertensión crónica; la glosa nombra la crisis]),
      decision(14, "8B2Z", [`8B2Z` incluye enfermedad cerebrovascular sin ACV]),
      decision(40, "6B0Z", [`6B0Z` es solo la ansiedad; el rango incluye estrés y somatomorfos]),
      decision(20, "NB9Z", [`NB9Z` es una zona del cuerpo; el rango es de causas externas]),
      decision(35, "MB23.S", [`MB23.S` supone intención suicida, que la glosa no informa]),
      decision(43, "ND9Z", [`ND9Z` es solo la piel; la glosa incluye la exposición al humo]),
    ),
    )
  },
  caption: [Causas con más de un código posible.],
) <decisiones>

= Resultados

== Precisión de la correspondencia

Las #nivel("Exacta").len() causas con un código exacto reúnen el #pct(suma(nivel("Exacta")), suma(detalle)) de las atenciones con detalle (@volumen). Del resto, más de la mitad corresponde a "Otras causas externas", que por definición agrupa lo que no está en otra línea y para la que difícilmente podría existir un equivalente exacto. Si se deja aparte esa línea, las causas _proxy_ representan el #pct(suma(nivel("Proxy")) - casos(20), suma(detalle)) de las atenciones.

El peso de cada causa es muy desigual, ya que IRA alta, otras causas externas y COVID-19 sin virus identificado suman el #pct(casos(10) + casos(20) + casos(31), suma(detalle)) de las atenciones, mientras que las quince menos frecuentes reúnen juntas el #pct(suma(detalle.sorted(key: f => int(f.casos)).slice(0, 15)), suma(detalle)). Por ese motivo los resultados se informan tanto en número de causas como en atenciones.

#figure(
  {
    set text(8.4pt)
    cetz.canvas({
      import cetz.draw: *
      let orden = detalle.sorted(key: f => -int(f.casos))
      let alto = 0.39
      let ancho = 5.9
      let x0 = 6.9
      let tope = int(orden.first().casos)
      for (i, f) in orden.enumerate() {
        let y = -i * alto
        let w = calc.max(int(f.casos) / tope * ancho, 0.03)
        content((x0 - 0.15, y), anchor: "east", f.glosa)
        rect(
          (x0, y - 0.12), (x0 + w, y + 0.12),
          fill: if f.precision == "Exacta" { oscuro } else { claro },
          stroke: 0.5pt + if f.precision == "Exacta" { oscuro } else { medio },
        )
        content((x0 + w + 0.12, y), anchor: "west", text(fill: medio, miles(int(f.casos))))
      }
      for (k, p) in ("Exacta", "Proxy").enumerate() {
        let y = -6.2 - k * 0.5
        rect((10.6, y - 0.12), (11, y + 0.12), fill: if k == 0 { oscuro } else { claro }, stroke: 0.5pt + if k == 0 { oscuro } else { medio })
        content((11.15, y), anchor: "west", [#p, #pct(suma(nivel(p)), suma(detalle))])
      }
    })
  },
  kind: image,
  caption: [Atenciones por causa, según la precisión de su código, 2019–2025.],
) <volumen>

== Diferencias con los totales del DEIS

Los totales por capítulo no coinciden con los subtotales que publica el DEIS, porque estos siguen los grupos del formulario (@efecto). La mayor diferencia está en el circulatorio, que pierde el ACV, mientras que el respiratorio pierde la influenza, que pasa a las enfermedades infecciosas junto con la diarrea aguda. La ideación suicida también queda en otro lugar, aunque no por un cambio entre revisiones, ya que en ambas es un síntoma y es el formulario el que la suma en salud mental.

#let resp = suma(capitulo("Sistema respiratorio"))
#let circ = suma(capitulo("Sistema circulatorio"))
#let ment = suma(capitulo("Trastornos mentales"))
#let infe = suma(capitulo("Infecciosas o parasitarias"))
#figure(
  tabla(
    (auto, auto, auto, auto, 1fr), (left, right, right, right, left),
    ([Grupo], [Formulario], [CIE-11], [Cambio], [Causa que se mueve]),
    (
      ([Respiratorio], miles(casos(2)), miles(resp), cambio(casos(2), resp), [Influenza, a infecciosas]),
      ([Circulatorio], miles(casos(12)), miles(circ), cambio(casos(12), circ), [ACV, a sistema nervioso]),
      ([Salud mental], miles(casos(36)), miles(ment), cambio(casos(36), ment), [Ideación suicida, a síntomas y signos]),
      ([Infecciosas], miles(casos(29)), miles(infe), cambio(casos(29), infe), [Influenza, desde respiratorio]),
      ([Trauma], miles(casos(18)), miles(suma(capitulo("Causas externas"))), cambio(casos(18), suma(capitulo("Causas externas"))), [Ninguna]),
    ),
  ),
  caption: [Atenciones por grupo del formulario y por capítulo de la CIE-11, 2019–2025.],
) <efecto>

= Validación

Para comprobar que cada causa estuviera en el grupo correcto del formulario, se sumaron las líneas de cada grupo y se compararon con el subtotal que publica el DEIS. En las causas respiratorias, circulatorias y de salud mental la suma es idéntica en todos los años, y en trauma la diferencia es de 4 atenciones entre #mill(casos(18)). Al construir la tabla y ejecutar sus pruebas se verifica también que los códigos existan en el archivo de la OMS y que todas las líneas presentes en los registros tengan uno. Los rangos CIE-10 de las causas tampoco se cruzan entre sí, de modo que ninguna categoría pertenece a dos líneas.

Las tablas de equivalencia de la OMS permiten además contrastar los códigos con una fuente externa. Se dejan fuera neumonía y las dos líneas de COVID-19, cuyo código proviene de esas mismas tablas y coincide por construcción. Las otras #elegidas.len() causas se asignaron comparando la glosa con los títulos de la CIE-11, y #con-rango.len() de ellas tienen un rango CIE-10 con el que comparar. Para cada una se observó en qué capítulo ubica la OMS las categorías de su rango, y en #(if coinciden.len() == con-rango.len() [todas] else [#coinciden.len()]) la mayor parte queda en el capítulo que se había asignado. La revisión llevó además a corregir dos códigos, los de bronquitis/bronquiolitis y trastornos neuróticos, que nombraban solo una de las enfermedades de la línea, sin que cambiara su capítulo.

En #(con-rango.len() - repartidas.len()) de esas causas el rango completo está en un solo capítulo, y las otras #repartidas.len() se muestran en la @capitulos. La más repartida es el ACV, donde #linea(14).en_capitulo de las #linea(14).categorias categorías pasan al sistema nervioso y las demás, que son oclusiones de arterias sin infarto, permanecen en el circulatorio. Como el formulario no las separa, la línea se asigna completa al capítulo donde está la mayoría. Estas proporciones cuentan categorías de la clasificación y no atenciones, de modo que el #pct(int(linea(14).en_capitulo), int(linea(14).categorias)) no significa que esa parte de los pacientes corresponda al sistema nervioso, algo que con los datos publicados no se puede calcular.

#figure(
  {
    set text(8.4pt)
    cetz.canvas({
      import cetz.draw: *
      let proporcion(f) = int(f.en_capitulo) / int(f.categorias)
      let alto = 0.46
      let ancho = 5.2
      let x0 = 6.9
      for (i, f) in repartidas.sorted(key: proporcion).enumerate() {
        let y = -i * alto
        let corte = x0 + proporcion(f) * ancho
        content((x0 - 0.15, y), anchor: "east", f.glosa)
        rect((corte, y - 0.13), (x0 + ancho, y + 0.13), fill: claro, stroke: 0.5pt + medio)
        rect((x0, y - 0.13), (corte, y + 0.13), fill: oscuro, stroke: 0.5pt + oscuro)
        content(
          (x0 + ancho + 0.15, y), anchor: "west",
          text(fill: medio)[#f.en_capitulo de #f.categorias (#pct(int(f.en_capitulo), int(f.categorias)))],
        )
      }
      let y = -repartidas.len() * alto - 0.2
      for (x, tono, borde, nombre) in ((x0, oscuro, oscuro, "Capítulo asignado"), (x0 + 3.1, claro, medio, "Otro capítulo")) {
        rect((x, y - 0.12), (x + 0.4, y + 0.12), fill: tono, stroke: 0.5pt + borde)
        content((x + 0.55, y), anchor: "west", nombre)
      }
    })
  },
  kind: image,
  caption: [Categorías CIE-10 del rango según el capítulo en que las ubica la OMS, en las causas que se reparten.],
) <capitulos>

El código admite una comparación más exigente, que es buscar si la OMS lleva alguna parte del rango al mismo código elegido. Esto ocurre en #respaldadas.len() de las #elegidas.len() causas, que reúnen el #pct(suma(respaldadas), suma(elegidas)) de sus atenciones, y la categoría correspondiente aparece en el anexo. La de IRA alta, por ejemplo, es #linea(10).respaldo, y la del ACV es #linea(14).respaldo, que nombra el accidente vascular sin especificar si es hemorrágico o isquémico. Las #(elegidas.len() - respaldadas.len()) restantes no coinciden por distintos motivos: en crisis hipertensiva e ideación suicida el rango CIE-10 es más general que la glosa, y se siguió esta última. En bronquitis/bronquiolitis y en crisis obstructiva bronquial la OMS lleva al código elegido el bloque completo, J20-J22 y J40-J47, mientras que el rango del formulario termina una categoría antes. En arritmia grave, la equivalencia de la arritmia sin especificar es `BE2Y`, que reúne otras enfermedades circulatorias, y se prefirió `BC9Z` porque nombra la arritmia, mientras que otros trastornos mentales no tiene un rango con el que comparar.

Aun cuando una parte del rango lleve al mismo código, este puede no representarlo completo, por lo que estas comparaciones no reemplazan la revisión clínica, que sigue pendiente.

= Alcance y limitaciones

Dado que el código se asigna a la línea del formulario y no a cada paciente, en las causas _proxy_ sirve para agrupar atenciones, pero no permite saber, por ejemplo, cuántas crisis obstructivas fueron por asma. La comparación se hizo además con los títulos de la CIE-11, sin revisar las inclusiones y exclusiones de cada código, y con rangos CIE-10 que en varias causas el DEIS publicó recién en 2026 y que se aplicaron a todo el período. En la crisis hipertensiva ese rango es I10.X, que corresponde a la hipertensión esencial, y se optó por seguir la glosa. En el ACV incluye también las secuelas y las oclusiones sin infarto, que `8B20` no nombra y que el formulario no permite separar. El rango también excede al código en infarto, que incluye los subsiguientes, en accidentes del tránsito, que incluye los ocurridos en trenes y fuera de la vía pública, y en ideación suicida.

En las hospitalizaciones solo se publican los subtotales por grupo, de manera que ahí no es posible separar el ACV ni la influenza y se mantienen los grupos de la CIE-10.

= Conclusión

Con la CIE-11 aplicada a todos los registros, las causas de urgencia de 2019 a 2025 se pueden seguir en una misma serie y comparar con otras fuentes que usen esa clasificación. El cambio de mayor magnitud es el del ACV, que representa el #pct(casos(14), casos(12)) de lo que el formulario cuenta como circulatorio y que ahora se encuentra en el sistema nervioso, aunque sigue siendo una línea separada y se puede reunir con las demás causas cardiovasculares por su `IdCausa`. Como la asignación está en una sola tabla, cualquier corrección que surja de la revisión clínica se aplica a los siete años a la vez.

#heading(numbering: none)[Fuentes]
#[
  #set par(hanging-indent: 1.5em, justify: false, leading: 0.6em, spacing: 0.8em)
  #set text(9.5pt)

  - Departamento de Estadísticas e Información de Salud (DEIS). _Atenciones de urgencia: datos abiertos_, 2019–2026. Ministerio de Salud de Chile. #link("https://deis.minsal.cl/#datosabiertos")

  - Organización Mundial de la Salud. _CIE-11 para estadísticas de mortalidad y morbilidad_ y tablas de equivalencia con la CIE-10, versión 2026-01. #link("https://icd.who.int/browse/2026-01/mms")

  - International Classification of Diseases, Eleventh Revision (ICD-11), World Health Organization (WHO) 2019, #link("https://icd.who.int/browse11"). Licensed under the Creative Commons Attribution-NoDerivatives 3.0 IGO licence (CC BY-ND 3.0 IGO).
]

#pagebreak()
#heading(numbering: none)[Anexo: causas de atención]

#show table: set text(8.2pt)
#set table(inset: (x: 4pt, y: 2.9pt))
#set par(leading: 0.7em)
#let filas = causas.filter(f => f.codigo_cie11 != "OP00" and f.IdCausa != "21" and not f.glosa.starts-with("Hospitalizaciones"))
#tabla(
  (auto, 1.25fr, 1fr, auto, 1.5fr, auto, 1.55cm), (right, left, left, left, left, left, left),
  ([Id], [Línea del formulario], [CIE-10], [CIE-11], [Título del código], [Precisión], [OMS]),
  filas.map(f => {
    let total = f.es_total == "true"
    let t(x) = if total { strong(x) } else { x }
    (
      f.IdCausa, t(f.glosa), if f.cie10 == "-" [–] else { f.cie10 }, raw(f.codigo_cie11),
      if total [Capítulo #f.codigo_cie11] else { f.descripcion_cie11 },
      if total [] else { f.precision },
      if total [] else if f.respaldo == "-" [–] else { f.respaldo },
    )
  }),
)
