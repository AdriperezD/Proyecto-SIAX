// Comportamiento de la unidad de rescate común a las dos variantes, a partir de que conoce su
// asignación. En cada instante actúa si le corresponde y avisa a la zona de que ha terminado. Cada variante
// define ofrecerse(R), con lo que hace una unidad libre al abrirse la ronda R.

{ include("mensajeria.asl") }
{ include("organizacion.asl") }

// Está ocupada mientras siga activo un foco que se le haya asignado. La zona retira foco_activo antes de
// publicar la ronda siguiente, así que al abrirse una ronda no se confunde con los focos ya cerrados.
ocupada :- en_curso(_).
en_curso(T) :- asignada(T) & foco_activo(T).

ultimo_objetivo(T, informar) :- lider(T, _).
ultimo_objetivo(T, intervenir) :- not lider(T, _).

// Todos los miembros de la coalición están en la casilla (X, Y).
han_llegado([], _, _).
han_llegado([[I, _] | Resto], X, Y) :- unidad(I, _, X, Y, _) & han_llegado(Resto, X, Y).

+!entrar_en_zona
    <- joinWorkspace(zona, _);
       lookupArtifact(zona_catastrofe, Zona);
       focus(Zona).

// A partir de aquí la unidad actúa por las obligaciones de la organización.
+!adoptar_rol(T, Rol)
    <- +asignada(T);
       lookupArtifact(T, Tarea);
       focus(Tarea);
       !observar_coalicion(T);
       !adoptar_en_coalicion(T, Rol);
       if (lider(T, _)) {
           !adoptar_en_coalicion(T, lider);
       };
       !observar_obligaciones(T).
-!adoptar_rol(T, _)[error_msg(M)] <- !abortar(M).

+obligation(Yo, _, committed(Yo, Mision, Esquema), _) : .my_name(Yo)
    <- !comprometerse(Mision, Esquema).

// Solo atiende a las obligaciones de la norma plazo, cuyo plazo es vencido(Esquema). Moise genera otra por cada
// objetivo, con plazo en tiempo real, que se cumple a la vez.
+obligation(Yo, _, done(Esquema, Objetivo, Yo), vencido(Esquema)) : .my_name(Yo) & en_curso(T)
    <- !cumplir(Objetivo, T, Esquema).

+!comprometerse(Mision, Esquema)
    <- lookupArtifact(Esquema, Id);
       commitMission(Mision)[artifact_id(Id)].
-!comprometerse(_, _)[error_msg(M)] <- !abortar(M).

+!cumplir(Objetivo, T, Esquema)
    <- !realizar(Objetivo, T);
       lookupArtifact(Esquema, Id);
       goalAchieved(Objetivo)[artifact_id(Id)];
       +cumplido(Objetivo, T).
-!cumplir(_, _, _)[error_msg(M)] <- !abortar(M).

+!realizar(desplazarse, T)
    <- ?foco(T, _, X, Y, _, _);
       .my_name(Yo);
       moverUnidad(Yo, X, Y);
       .print("Sale hacia ", T, " en (", X, ", ", Y, ")");
       !terminar_instante;
       .wait(ha_llegado(T)).
// Las capacidades se aportan estando en el foco: es atender quien comprueba la cobertura.
+!realizar(intervenir, _).
+!realizar(informar, T)
    <- ?lider(T, C);
       lookupArtifact(T, Tarea);
       atender(C)[artifact_id(Tarea)];
       ?estado(T, E);
       ?instante(Tau);
       .print("Atendido ", T, " en el instante ", Tau, ": ", E).

// En el instante 0 la unidad termina al entrar en la zona, no aquí. Sin focos activos ni por aparecer deja de
// terminar los instantes, para que el tiempo se detenga mientras se hacen los últimos repartos.
+instante(Tau) : Tau > 0 & (foco_activo(_) | (focos_por_aparecer(N) & N > 0))
    <- !avanzar_en_foco;
       !terminar_instante.

// La zona espera a que todas las unidades terminen también la ronda. Las libres lo hacen al recibir
// respuesta, de modo que el tiempo no avanza mientras se forman las coaliciones.
+ronda(R, _) : R > 0 & ocupada <- !terminar_instante.
+ronda(R, _) : R > 0 <- !ofrecerse(R).

// Si ha llegado toda la coalición, el foco se atiende en este instante: la unidad no lo termina hasta cumplir su
// último objetivo.
+!avanzar_en_foco
    :  en_curso(T) & foco(T, _, X, Y, _, _) & .my_name(Yo) & unidad(Yo, _, X, Y, _)
    <- +ha_llegado(T);
       if (coalicion_asignada(_, T, C) & han_llegado(C, X, Y)) {
           ?ultimo_objetivo(T, Objetivo);
           .wait(cumplido(Objetivo, T));
       }.
+!avanzar_en_foco.

-foco_activo(T) : asignada(T) <- !abandonar_coalicion(T).
-!abandonar_coalicion(_)[error_msg(M)] <- !abortar(M).

+!terminar_instante
    <- .my_name(Yo);
       avanzarTiempo(Yo).
-!terminar_instante[error_msg(M)] <- !abortar(M).

// Sin esta unidad el tiempo no avanzaría, así que un fallo del programa detiene la ejecución.
+!abortar(M)
    <- .print("Error en la unidad: ", M);
       .stopMAS(0, 1).
