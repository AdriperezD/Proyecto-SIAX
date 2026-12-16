# Plantilla de Memoria Técnica

## Portada

- Título del proyecto
- Asignatura: Sistemas Basados en Agentes
- Curso académico
- Integrantes del equipo
- Coordinador del grupo
- Fecha de entrega

---

## Resumen

(200-300 palabras)

Debe describir:

- Problema abordado.
- Técnica de MAS Foundations utilizada.
- Solución propuesta.
- Validación mediante Jason/JaCaMo.
- Principales conclusiones.

## Palabras clave

Entre 5 y 8 palabras clave.

Ejemplo:

> Sistemas Multiagente, DCOP, Jason, JaCaMo, Coordinación Distribuida.

---

## Índice

Generado automáticamente.

---

# Parte I. Estudio Teórico (10 Ptos)

---

## Capítulo 1. Introducción

### 1.1 Motivación

¿Por qué es relevante el problema?

### 1.2 Contexto

Descripción del dominio.

### 1.3 Objetivos

#### Objetivo general

#### Objetivos específicos

---

## Capítulo 2. Fundamentación Teórica

### 2.1 Área de Multiagent Systems Foundations

Indicar claramente la temática:

- DCSP
- DCOP
- Teoría de Juegos
- Coaliciones
- Negociación
- Subastas
- Social Choice
- Razonamiento Epistémico
- Comunicación entre agentes

### 2.2 Conceptos fundamentales

Explicación formal de los conceptos usados.

#### Definiciones

Ejemplo:

- Agente
- Utilidad
- Restricción
- Coalición
- Equilibrio de Nash
- Función social

### 2.3 Formalización matemática

Cuando proceda:

- Funciones de utilidad
- Restricciones
- Matrices de pago
- Funciones objetivo

---

## Capítulo 3. Estado del Arte

### 3.1 Revisión bibliográfica

Mínimo:

- 15 referencias científicas
- Al menos 8 artículos recientes

### 3.2 Soluciones existentes

Comparación crítica de trabajos relacionados.

#### Tabla comparativa

- Enfoque
- Técnicas utilizadas
- Ventajas
- Limitaciones

### 3.3 Huecos de investigación identificados

¿Qué problemas siguen abiertos?

---

## Capítulo 4. Diseño Conceptual de la Solución

### 4.1 Descripción del problema

Definición formal.

### 4.2 Identificación de agentes

Para cada agente:

#### Nombre

#### Responsabilidades

#### Objetivos

#### Capacidades

#### Información conocida

---

### 4.3 Interacciones

Descripción de:

- Cooperación
- Competencia
- Negociación
- Comunicación

---

### 4.4 Arquitectura Multiagente

Diagrama UML o INGENIAS.

Ejemplo:

```
+-----------+
| Agente A  |
+-----------+
      |
      |
+-----------+
| Artefacto |
+-----------+
      |
      |
+-----------+
| Agente B  |
+-----------+
```

---

### 4.5 Justificación teórica

Explicar:

- Por qué se eligió la técnica.
- Ventajas frente a alternativas.
- Relación con MAS Foundations.

---

# Parte II. Solución Práctica con Jason/JaCaMo (15 Ptos)

---

## Capítulo 5. Diseño de la Implementación

### 5.1 Arquitectura JaCaMo

Descripción general.

#### Organización

#### Agentes Jason

#### Artefactos CArtAgO

#### Entorno

---

### 5.2 Modelo de Agentes

Para cada agente:

#### Creencias

#### Objetivos

#### Planes

#### Eventos

---

Ejemplo:

```
+!asignar_plaza
    <- buscar_plaza;
       reservar_plaza.
```

---

### 5.3 Protocolo de Comunicación

Mensajes utilizados.

Ejemplo:

```
request
inform
propose
accept
reject
```

---

### 5.4 Artefactos CArtAgO

Descripción:

#### Funciones

#### Operaciones

#### Observables

Ejemplo:

```
reserveSpot()
releaseSpot()
```

---

## Capítulo 6. Escenarios Experimentales

### 6.1 Configuración

Hardware y software.

#### Versiones

- Java
- Jason
- JaCaMo

---

### 6.2 Escenario 1

Descripción.

#### Hipótesis

#### Variables

#### Métricas

---

### 6.3 Escenario 2

...

---

### 6.4 Escenario N

...

---

## Capítulo 7. Resultados

### 7.1 Resultados obtenidos

Tablas y gráficos.

---

### 7.2 Análisis

Interpretación de resultados.

### 7.3 Comparación con la teoría

Responder:

- ¿Los resultados confirman las hipótesis?
- ¿Se observan comportamientos emergentes?
- ¿Aparecen limitaciones?

---

## Capítulo 8. Discusión

### 8.1 Fortalezas

### 8.2 Debilidades

### 8.3 Limitaciones

### 8.4 Posibles mejoras

---

## Capítulo 9. Conclusiones

### 9.1 Conclusiones teóricas

¿Qué se aprendió sobre la técnica MAS?

### 9.2 Conclusiones prácticas

¿Qué aporta la implementación Jason/JaCaMo?

### 9.3 Trabajo futuro

Líneas de continuación.

---

## Bibliografía

Formato IEEE o ACM.

Ejemplo:

> [1] Y. Shoham and K. Leyton-Brown,
> Multiagent Systems:
> Algorithmic, Game-Theoretic and Logical Foundations,
> Cambridge University Press, 2009.

---

## Anexos

### Anexo A. Código fuente relevante

Fragmentos importantes.

### Anexo B. Diagramas completos

- UML
- INGENIAS, Prometheus, Gaia, Tropos, ....
- AUML

### Anexo C. Experimentos adicionales

Resultados no incluidos en el cuerpo principal.

### Anexo D. Manual de ejecución

Pasos para ejecutar:

```
jacamo project.jcm
```

---

## Criterio fundamental

La memoria debe mostrar explícitamente la trazabilidad:

```
Concepto MAS Foundations
↓
Modelo teórico
↓
Diseño multiagente
↓
Implementación Jason/JaCaMo
↓
Experimentos
↓
Validación de hipótesis
```

De esta forma, los estudiantes demuestran no solo que saben programar agentes en Jason/JaCaMo, sino que comprenden y aplican rigurosamente los fundamentos algorítmicos, lógicos y de teoría de juegos estudiados en Multiagent Systems Foundations.
