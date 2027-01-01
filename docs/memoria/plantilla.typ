// ============================================================
//  Plantilla de la memoria — Coaliciones de Rescate
//  Tipografía: Libertinus Serif (incluida en Typst)
// ============================================================

#let rojo = rgb("#a11d21")
#let gris = rgb("#6b6b6b")
#let rosa = rgb("#f2d7d9")

// ---------- Variables matemáticas en cursiva (cap_i, req_t, ...) ----------
#let cap = math.italic("cap")
#let req = math.italic("req")
#let pos = math.italic("pos")
#let vel = math.italic("vel")
#let loc = math.italic("loc")
#let dl = math.italic("dl")
#let lleg = math.italic("lleg")
#let Rol = math.upright("Rol")
#let Core = math.upright("Core")
#let CS = $C S$

// ---------- Recuadro de ejemplo (fondo gris) ----------
#let ejemplo(partible: true, cuerpo) = block(
  breakable: partible,
  fill: luma(244),
  inset: (x: 9pt, y: 8pt),
  radius: 3pt,
  width: 100%,
  above: 1.1em,
  below: 1.1em,
  text(size: 11pt, cuerpo),
)

// ---------- Tablas agrupadas: filas con el nombre de cada grupo y solo líneas horizontales ----------
#let lineas-grupo = (x: none, y: 0.5pt + luma(215))
#let fila-grupo(columnas, cuerpo) = table.cell(
  colspan: columnas,
  fill: rgb("#fbf3f4"),
  inset: (x: 5pt, y: 7pt),
  text(weight: "bold", underline(offset: 2pt, cuerpo)),
)

// ---------- Justificación (prueba) ----------
#let justificacion(cuerpo) = [_Justificación._ #cuerpo #h(1fr) $square$]

// ---------- Numeración de encabezados ----------
// Nivel 1: «Capítulo I.»   Niveles 2 y 3: «1.1», «2.2.3»
#let num-capitulo(..n) = {
  let n = n.pos()
  if n.len() == 1 { "Capítulo " + numbering("I.", n.at(0)) } else { numbering("1.1", ..n) }
}
// Anexos: «Anexo A.»   y «A.1»
#let num-anexo(..n) = {
  let n = n.pos()
  if n.len() == 1 { "Anexo " + numbering("A.", n.at(0)) } else { numbering("A.1", ..n) }
}

// ---------- Plantilla principal ----------
#let memoria(
  titulo: "",
  subtitulo: [],
  autores: (),
  doc,
) = {
  set document(title: titulo, author: autores)
  set text(font: "Libertinus Serif", size: 11pt, lang: "es", region: "es")
  set page(paper: "a4", margin: (x: 2.5cm, top: 2.5cm, bottom: 2.5cm))
  set par(justify: true, leading: 0.62em, spacing: 0.9em)

  // Encabezados
  set heading(numbering: num-capitulo, supplement: "Sección")
  show heading: set text(fill: rojo)
  show heading.where(level: 1): it => {
    pagebreak(weak: true)
    v(0.4cm)
    text(size: 22pt, weight: "bold", it)
    v(0.7cm)
  }
  show heading.where(level: 2): it => block(above: 1.6em, below: 0.9em, text(size: 15pt, weight: "bold", it))
  show heading.where(level: 3): it => block(
    above: 1.3em, below: 0.7em,
    text(size: 12pt, weight: "semibold", fill: gris, it),
  )

  // Listas
  set list(indent: 0.6em, marker: [•])
  set enum(indent: 0.6em)
  set terms(separator: h(0.6em), hanging-indent: 2em)

  // Ecuaciones numeradas
  set math.equation(numbering: "(1)", supplement: "Ecuación")

  // Figuras y tablas
  set figure.caption(separator: ": ")
  show figure.caption: set text(size: 9.6pt)
  show figure.where(kind: table): set figure.caption(position: top)
  set figure(gap: 0.8em)
  set table(
    stroke: 0.5pt + luma(150),
    inset: (x: 5pt, y: 5pt),
    align: left,
    fill: (_, y) => if y == 0 { rosa },
  )
  show table: set text(size: 11pt)
  show table: set par(justify: false)
  show table.cell.where(y: 0): set text(weight: "bold")

  // Índice
  show outline.entry.where(level: 1): set block(above: 0.7em)

  doc
}

// ---------- Portada ----------
#let portada(titulo: "", subtitulo: [], asignatura: [], coordinador: [], miembros: [], fecha: []) = {
  set page(numbering: none)
  set align(center)
  v(4.2cm)
  text(size: 24pt, weight: "bold", fill: rojo, titulo)
  v(0.9cm)
  text(size: 13pt, subtitulo)
  v(3.3cm)
  set text(size: 11pt)
  asignatura
  v(0.5em)
  [*Coordinador del equipo:* #coordinador \ *Miembros:* #miembros]
  v(0.5em)
  fecha
  pagebreak()
}
