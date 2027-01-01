// ============================================================
//  Memoria — Coaliciones de Rescate
//  Compilar:  typst compile main.typ
//  En vivo:   typst watch main.typ
// ============================================================

#import "plantilla.typ": *

#show: memoria.with(
  titulo: "Coaliciones de Rescate — Memoria",
  autores: ("Adrián Pérez Domínguez", "David Rodríguez Dagas", "Gabriel Macías Santiago"),
)

#portada(
  titulo: "COALICIONES DE RESCATE",
  subtitulo: [Sistema Multiagente para la respuesta a una catástrofe urbana \ mediante la formación de coaliciones de equipos de rescate],
  asignatura: [Sistemas Basados en Agentes, 4º curso de GRIA \ Curso académico 2026-2027],
  coordinador: [Gabriel Macías Santiago],
  miembros: [Adrián Pérez Domínguez, David Rodríguez Dagas y Gabriel Macías Santiago],
  fecha: [Fecha de entrega: 4 de enero de 2027],
)

#set page(numbering: "1")

#include "capitulos/00_resumen.typ"

#outline(title: "Índice", depth: 2, indent: auto)

#include "capitulos/01_introduccion.typ"
#include "capitulos/02_fundamentacion.typ"
#include "capitulos/03_estado_del_arte.typ"
#include "capitulos/04_diseno.typ"
#include "capitulos/05_implementacion.typ"
#include "capitulos/06_escenarios.typ"
#include "capitulos/07_resultados.typ"
#include "capitulos/08_discusion.typ"
#include "capitulos/09_conclusiones.typ"

// Ajustes del formato IEEE para que coincida con la versión del grupo
#show bibliography: it => {
  show "y others": "et al."
  show ", y ": " y "
  show "Eds.,": "Eds."
  show "technical report": "informe técnico"
  show regex("n\.º (29|122021)"): m => "art. " + m.text
  show regex("\. en Synthesis"): ", ser. Synthesis"
  show "». 20": "», 20"
  it
}
#bibliography("referencias.bib", title: "Bibliografía", style: "ieee")

// ---------- Anexos ----------
#counter(heading).update(0)
#set heading(numbering: num-anexo, supplement: "Anexo")

#include "capitulos/A_codigo.typ"
#include "capitulos/B_diagramas.typ"
#include "capitulos/C_experimentos.typ"
#include "capitulos/D_manual.typ"
#include "capitulos/E_uso_ia.typ"
