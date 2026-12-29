/**
 * Algoritmos de generación de estructuras de coaliciones (CSG), en Java. Los agentes los usan a través de
 * la acción interna {@code rescate.csg.formar}. La formación tiene dos fases:
 * <ol>
 *   <li>Enumeración, común a todas las estrategias: obtiene todas las coaliciones minimales factibles de
 *       cada foco ({@link rescate.modelo.Factibilidad#coalicionesMinimales}).</li>
 *   <li>Búsqueda, propia de cada estrategia: elige como mucho una de ellas por foco, asegurándose de que
 *       ninguna unidad sea asignada a más de un foco.</li>
 * </ol>
 *
 * <p>Componentes:
 * <ul>
 *   <li>{@link rescate.csg.formar}: traduce los términos de Jason a objetos del modelo, ejecuta las dos
 *       fases y traduce el resultado a términos de Jason.</li>
 *   <li>{@link rescate.csg.EstrategiaCSG}: interfaz común de los algoritmos. Cada uno la implementa en
 *       su propia clase.</li>
 *   <li>{@link rescate.csg.JuegoConjunto}: expresa la ronda como un juego con un solo valor por coalición,
 *       el que suponen IDP e IP <em>anytime</em>.</li>
 *   <li>{@link rescate.csg.FocoAFoco}: aplica esos mismos algoritmos a cada foco por separado.</li>
 *   <li>{@link rescate.csg.IdpAdaptado} e {@link rescate.csg.IpAnytimeAdaptado}: versiones de los algoritmos que
 *       trabajan directamente con un valor por coalición y foco.</li>
 *   <li>{@link rescate.csg.Ronda}: datos de la ronda que comparten todas estas variantes.</li>
 * </ul>
 */
package rescate.csg;
