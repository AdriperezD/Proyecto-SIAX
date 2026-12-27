// Comportamiento de la unidad de rescate común a las dos variantes, a partir de que conoce su
// asignación. En cada instante actúa si le corresponde y avisa a la zona de que ha terminado. Cada variante
// define ofrecerse(R), con lo que hace una unidad libre al abrirse la ronda R.

{ include("mensajeria.asl") }
{ include("organizacion.asl") }
{ include("coaliciones.asl") }

// Forma parte de la coalición C, que tiene que atender el foco T. La zona publica que un foco se ha cerrado, o que
// su coalición ha fallado, antes que la ronda siguiente, así que al abrirse una ronda no se confunde con ellos.
en_curso(R, T, C) :- .my_name(Yo) & vigente(R, T, C) & .member([Yo, _], C).
estoy_averiada :- .my_name(Yo) & averiada(Yo).

ultimo_objetivo(R, T, informar) :- lider(R, T, _).
ultimo_objetivo(R, T, intervenir) :- not lider(R, T, _).

// Quién atiende el foco si falta algún miembro: el líder o, si es él quien falta, el de menor id de los Activos.
encargado(R, T, Activos, I) :- lidera(R, T, I) & .member([I, _], Activos).
encargado(R, T, Activos, I) :-
    lidera(R, T, L) & not .member([L, _], Activos) & .findall(J, .member([J, _], Activos), Ids) & .min(Ids, I).

// Todos los miembros de la coalición están en la casilla (X, Y).
han_llegado([], _, _).
han_llegado([[I, _] | Resto], X, Y) :- unidad(I, _, X, Y, _) & han_llegado(Resto, X, Y).

+!entrar_en_zona
    <- joinWorkspace(zona, _);
       lookupArtifact(zona_catastrofe, Zona);
       focus(Zona).

// A partir de aquí la unidad actúa por las obligaciones de la organización.
+!adoptar_rol(R, T, Rol)
    <- lookupArtifact(T, Tarea);
       focus(Tarea);
       !observar_coalicion(R, T);
       !adoptar_en_coalicion(R, T, Rol);
       if (lider(R, T, _)) {
           !adoptar_en_coalicion(R, T, lider);
       };
       !observar_obligaciones(R, T).
-!adoptar_rol(_, _, _)[error_msg(M)] <- !abortar(M).

+obligation(Yo, _, committed(Yo, Mision, Esquema), _) : .my_name(Yo)
    <- !comprometerse(Mision, Esquema).

// Solo atiende a las obligaciones de la norma plazo, cuyo plazo es vencido(Esquema). Moise genera otra por cada
// objetivo, con plazo en tiempo real, que se cumple a la vez.
+obligation(Yo, _, done(Esquema, Objetivo, Yo), vencido(Esquema)) : .my_name(Yo) & en_curso(R, T, _)
    <- !cumplir(Objetivo, R, T, Esquema).

+!comprometerse(Mision, Esquema)
    <- lookupArtifact(Esquema, Id);
       commitMission(Mision)[artifact_id(Id)].
-!comprometerse(_, _)[error_msg(M)] <- !abortar(M).

+!cumplir(Objetivo, R, T, Esquema)
    <- !realizar(Objetivo, R, T);
       lookupArtifact(Esquema, Id);
       goalAchieved(Objetivo)[artifact_id(Id)];
       +cumplido(Objetivo, R, T).
-!cumplir(_, _, _, _)[error_msg(M)] <- !abortar(M).

+!realizar(desplazarse, R, T)
    <- // El líder es el único comprometido con informar. Se anota ahora porque el esquema puede haberse destruido
       // cuando haga falta saberlo.
       ?nombre_esquema(R, T, NombreEsquema);
       lookupArtifact(NombreEsquema, Esquema);
       .wait(goalState(_, informar, [_], _, _)[artifact_id(Esquema)]);
       ?goalState(_, informar, [Lider], _, _)[artifact_id(Esquema)];
       +lidera(R, T, Lider);
       ?foco(T, _, X, Y, _, _);
       .my_name(Yo);
       moverUnidad(Yo, X, Y);
       .print("Sale hacia ", T, " en (", X, ", ", Y, ")");
       !terminar_instante;
       .wait(ha_llegado(R, T)).
// Las capacidades se aportan estando en el foco: es atender quien comprueba la cobertura.
+!realizar(intervenir, _, _).
+!realizar(informar, R, T)
    <- ?lider(R, T, C);
       !atender_foco(T, C).

+!atender_foco(T, C)
    <- lookupArtifact(T, Tarea);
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
+ronda(R, _) : R > 0 & (en_curso(_, _, _) | estoy_averiada) <- !terminar_instante.
+ronda(R, _) : R > 0 <- !ofrecerse(R).

// Si ha llegado toda la coalición, el foco se atiende en este instante: la unidad no lo termina hasta cumplir su
// último objetivo. Si se ha averiado alguna, se atiende con las demás cuando han llegado todas.
+!avanzar_en_foco
    :  en_curso(R, T, C) & foco(T, _, X, Y, _, _) & .my_name(Yo) & unidad(Yo, _, X, Y, _) & not averiada(Yo)
    <- +ha_llegado(R, T);
       .wait(cumplido(desplazarse, R, T));
       .findall([I, Rol], .member([I, Rol], C) & not averiada(I), Activos);
       if (han_llegado(Activos, X, Y)) {
           if (Activos == C) {
               ?ultimo_objetivo(R, T, Objetivo);
               .wait(cumplido(Objetivo, R, T));
           } else {
               !atender_sin_averiadas(R, T, Activos);
           };
       }.
+!avanzar_en_foco.
-!avanzar_en_foco[error_msg(M)] <- !abortar(M).

// Con una unidad averiada el esquema no puede pasar de desplazarse, así que esto no responde a una obligación.
+!atender_sin_averiadas(R, T, Activos) : .my_name(Yo) & encargado(R, T, Activos, Yo)
    <- ?nombre_esquema(R, T, NombreEsquema);
       lookupArtifact(NombreEsquema, Esquema);
       // Antes tiene que constar que las demás han llegado, para que no se les atribuya el incumplimiento.
       .wait(goalState(_, desplazarse, _, Hechos, _)[artifact_id(Esquema)] &
             not (.member([I, _], Activos) & not .member(I, Hechos)));
       !atender_foco(T, Activos).
+!atender_sin_averiadas(_, _, _).

+averiada(Yo) : .my_name(Yo) & unidad(Yo, _, X, Y, _) <- .print("Se avería en (", X, ", ", Y, ")").

-foco_activo(T) : .my_name(Yo) & coalicion_asignada(R, T, C) & .member([Yo, _], C) & not coalicion_fallida(R, T)
    <- !abandonar_coalicion(R, T).
+coalicion_fallida(R, T) : .my_name(Yo) & coalicion_asignada(R, T, C) & .member([Yo, _], C)
    <- !abandonar_coalicion(R, T).
-!abandonar_coalicion(_, _)[error_msg(M)] <- !abortar(M).

+!terminar_instante
    <- .my_name(Yo);
       avanzarTiempo(Yo).
-!terminar_instante[error_msg(M)] <- !abortar(M).

// Sin esta unidad el tiempo no avanzaría, así que un fallo del programa detiene la ejecución.
+!abortar(M)
    <- .print("Error en la unidad: ", M);
       .stopMAS(0, 1).
