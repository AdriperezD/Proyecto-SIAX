// Grupos Moise de la organización de rescate.xml, que crea el lanzador en el artefacto organizacion.
//
// Un cambio que ocurre mientras un agente empieza a observar un artefacto se puede perder. Por eso cada agente
// se enfoca en ellos antes de que pueda cambiar lo que espera de cada uno.

nombre_grupo(T, Grupo) :- .concat("coalicion_", T, Grupo).
nombre_esquema(T, Esquema) :- .concat("atender_", T, Esquema).

// Crea el grupo de la coalición C, asignada al foco T, con tantos miembros de cada especialidad como tiene C,
// y su esquema atender_foco, del que el grupo se hace responsable cuando todos han adoptado su rol.
// Hay que crearlo antes de asignar el foco, porque sus miembros pueden adoptar su rol en cuanto se asigna.
+!crear_coalicion(T, C)
    <- lookupArtifact(organizacion, Org);
       ?nombre_grupo(T, Nombre);
       createGroup(Nombre, "Coalicion", Grupo)[artifact_id(Org)];
       focus(Grupo);
       for (.member(Rol, [sanitario, bombero, canino, excarcelacion, dron])) {
           .count(.member([_, Rol], C), N);
           setCardinality(role, Rol, N, N)[artifact_id(Grupo)];
       };
       ?nombre_esquema(T, NombreEsquema);
       createScheme(NombreEsquema, atender_foco, Esquema)[artifact_id(Org)];
       focus(Esquema);
       // Ningún objetivo se puede empezar hasta que se han comprometido todos los miembros.
       .length(C, Miembros);
       setCardinality(mission, m_desplazarse, Miembros, Miembros)[artifact_id(Esquema)];
       setCardinality(mission, m_intervenir, Miembros, Miembros)[artifact_id(Esquema)];
       addSchemeWhenFormationOk(NombreEsquema)[artifact_id(Grupo)].

// Hay que observar el grupo antes de adoptar un rol en él: su esquema se asocia cuando están todos.
+!observar_coalicion(T)
    <- ?nombre_grupo(T, Nombre);
       lookupArtifact(Nombre, Grupo);
       focus(Grupo).

+!adoptar_en_coalicion(T, Rol)
    <- ?nombre_grupo(T, Nombre);
       lookupArtifact(Nombre, Grupo);
       adoptRole(Rol)[artifact_id(Grupo)].

// Observa las obligaciones de la coalición del foco T. Moise las publica en un artefacto que crea al asociar el
// esquema al grupo.
+!observar_obligaciones(T)
    <- ?nombre_grupo(T, Nombre);
       ?nombre_esquema(T, NombreEsquema);
       lookupArtifact(Nombre, Grupo);
       .wait(schemes([_])[artifact_id(Grupo)]);
       .concat(Nombre, ".", NombreEsquema, NombreNormas);
       lookupArtifact(NombreNormas, Normas);
       focus(Normas).

// Deja los roles del grupo del foco T cuando quien lo creó ha destruido su esquema: antes Moise no lo permite.
+!abandonar_coalicion(T)
    <- ?nombre_grupo(T, Nombre);
       lookupArtifact(Nombre, Grupo);
       .wait(schemes([])[artifact_id(Grupo)]);
       // Si el foco ha caducado, la unidad puede estar todavía de camino.
       .drop_intention(realizar(desplazarse, T));
       .my_name(Yo);
       for (play(Yo, Rol, _)[artifact_id(Grupo)]) {
           leaveRole(Rol)[artifact_id(Grupo)];
       }.

// Quien crea la coalición la disuelve al cerrarse el foco T. Si ha caducado, antes registra las obligaciones que
// quedan sin cumplir.
+!supervisar_coalicion(T)
    <- .wait(estado(T, resuelto) | estado(T, caducado));
       ?nombre_grupo(T, Nombre);
       ?nombre_esquema(T, NombreEsquema);
       if (estado(T, caducado)) {
           .concat(Nombre, ".", NombreEsquema, NombreNormas);
           lookupArtifact(NombreNormas, Normas);
           focus(Normas);
           !registrar_incumplimientos(NombreEsquema, Normas);
       } else {
           // El líder cumple informar después de cerrarse el foco.
           lookupArtifact(NombreEsquema, Esquema);
           .wait(goalState(_, informar, _, _, satisfied)[artifact_id(Esquema)]);
       };
       lookupArtifact(organizacion, Org);
       destroyScheme(NombreEsquema)[artifact_id(Org)];
       lookupArtifact(Nombre, Grupo);
       .wait(not play(_, _, _)[artifact_id(Grupo)]);
       destroyGroup(Nombre)[artifact_id(Org)].
-!supervisar_coalicion(_)[error_msg(M)] <- !abortar(M).

// El plazo dl_t ha vencido en la simulación: se comunica a Moise, que marca como incumplidas las obligaciones de la
// norma plazo que siguen activas y lo notifica con una señal por cada una.
+!registrar_incumplimientos(NombreEsquema, Normas)
    <- .count(obligation(_, _, _, vencido(_))[artifact_id(Normas)], N);
       .concat("vencido(", NombreEsquema, ")", Vencido);
       addFact(Vencido)[artifact_id(Normas)];
       .wait(.count(incumplida(Normas, _, _), N));
       for (incumplida(Normas, Ag, Objetivo)) {
           .print("Obligación incumplida en ", NombreEsquema, ": ", Ag, " no ha cumplido ", Objetivo);
           registrar(obligacion_incumplida);
       }.
+oblUnfulfilled(obligation(Ag, _, done(E, Objetivo, Ag), vencido(E)))[artifact_id(Normas)]
    <- +incumplida(Normas, Ag, Objetivo).
