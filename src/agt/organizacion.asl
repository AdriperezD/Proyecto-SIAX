// Grupos Moise de la organización de rescate.xml, que crea el lanzador en el artefacto organizacion.
//
// Un cambio que ocurre mientras un agente empieza a observar un artefacto se puede perder. Por eso cada agente
// se enfoca en ellos antes de que pueda cambiar lo que espera de cada uno.

// Llevan la ronda porque un foco puede tener otra coalición si falla la primera.
nombre_grupo(R, T, Grupo) :- .concat("coalicion_", T, "_", R, Grupo).
nombre_esquema(R, T, Esquema) :- .concat("atender_", T, "_", R, Esquema).

// Crea el grupo de la coalición C, asignada al foco T en la ronda R, con tantos miembros de cada especialidad como tiene C,
// y su esquema atender_foco, del que el grupo se hace responsable cuando todos han adoptado su rol.
// Hay que crearlo antes de asignar el foco, porque sus miembros pueden adoptar su rol en cuanto se asigna.
+!crear_coalicion(R, T, C)
    <- lookupArtifact(organizacion, Org);
       ?nombre_grupo(R, T, Nombre);
       createGroup(Nombre, "Coalicion", Grupo)[artifact_id(Org)];
       focus(Grupo);
       for (.member(Rol, [sanitario, bombero, canino, excarcelacion, dron])) {
           .count(.member([_, Rol], C), N);
           setCardinality(role, Rol, N, N)[artifact_id(Grupo)];
       };
       ?nombre_esquema(R, T, NombreEsquema);
       createScheme(NombreEsquema, atender_foco, Esquema)[artifact_id(Org)];
       focus(Esquema);
       // Ningún objetivo se puede empezar hasta que se han comprometido todos los miembros.
       .length(C, Miembros);
       setCardinality(mission, m_desplazarse, Miembros, Miembros)[artifact_id(Esquema)];
       setCardinality(mission, m_intervenir, Miembros, Miembros)[artifact_id(Esquema)];
       addSchemeWhenFormationOk(NombreEsquema)[artifact_id(Grupo)].

// Hay que observarlos antes de adoptar un rol: el esquema se asocia al grupo, y empieza, cuando están todos.
+!observar_coalicion(R, T)
    <- ?nombre_grupo(R, T, Nombre);
       lookupArtifact(Nombre, Grupo);
       focus(Grupo);
       ?nombre_esquema(R, T, NombreEsquema);
       lookupArtifact(NombreEsquema, Esquema);
       focus(Esquema).

+!adoptar_en_coalicion(R, T, Rol)
    <- ?nombre_grupo(R, T, Nombre);
       lookupArtifact(Nombre, Grupo);
       adoptRole(Rol)[artifact_id(Grupo)].

// Observa las obligaciones de la coalición del foco T. Moise las publica en un artefacto que crea al asociar el
// esquema al grupo.
+!observar_obligaciones(R, T)
    <- ?nombre_grupo(R, T, Nombre);
       ?nombre_esquema(R, T, NombreEsquema);
       lookupArtifact(Nombre, Grupo);
       .wait(schemes([_])[artifact_id(Grupo)]);
       .concat(Nombre, ".", NombreEsquema, NombreNormas);
       lookupArtifact(NombreNormas, Normas);
       focus(Normas).

// Deja los roles del grupo del foco T cuando quien lo creó ha destruido su esquema: antes Moise no lo permite.
+!abandonar_coalicion(R, T)
    <- ?nombre_grupo(R, T, Nombre);
       lookupArtifact(Nombre, Grupo);
       .wait(schemes([])[artifact_id(Grupo)]);
       // Si se ha disuelto por una avería, la unidad puede no haber terminado de desplazarse.
       .drop_intention(realizar(desplazarse, R, T));
       .my_name(Yo);
       for (play(Yo, Rol, _)[artifact_id(Grupo)]) {
           leaveRole(Rol)[artifact_id(Grupo)];
       }.

// Quien crea la coalición la disuelve cuando se cierra el foco T o cuando se avería alguno de sus miembros. Antes
// registra las obligaciones que quedan sin cumplir: si se ha averiado alguno, solo las suyas, y si el foco ha
// caducado, las de todos los que no han cumplido el objetivo en curso.
+!supervisar_coalicion(R, T)
    <- .wait(coalicion_fallida(R, T, _) | estado(T, resuelto) | estado(T, caducado));
       ?nombre_grupo(R, T, Nombre);
       ?nombre_esquema(R, T, NombreEsquema);
       lookupArtifact(NombreEsquema, Esquema);
       if (coalicion_fallida(R, T, Averiadas)) {
           !registrar_incumplimientos(Nombre, NombreEsquema, Averiadas);
       } elif (estado(T, caducado)) {
           .findall(Ag, goalState(_, _, Comprometidos, Hechos, enabled)[artifact_id(Esquema)] &
                        .member(Ag, Comprometidos) & not .member(Ag, Hechos), Incumplidores);
           !registrar_incumplimientos(Nombre, NombreEsquema, Incumplidores);
       } else {
           // El líder cumple informar después de cerrarse el foco.
           .wait(goalState(_, informar, _, _, satisfied)[artifact_id(Esquema)]);
       };
       lookupArtifact(organizacion, Org);
       destroyScheme(NombreEsquema)[artifact_id(Org)];
       lookupArtifact(Nombre, Grupo);
       .wait(not play(_, _, _)[artifact_id(Grupo)]);
       destroyGroup(Nombre)[artifact_id(Org)].
-!supervisar_coalicion(_, _)[error_msg(M)] <- !abortar(M).

// Comunica a Moise que el plazo de los Incumplidores ha vencido. Moise marca como incumplida la obligación de la
// norma plazo que tenía activa cada uno, y lo notifica con una señal por cada una.
+!registrar_incumplimientos(NombreGrupo, NombreEsquema, Incumplidores)
    <- .concat(NombreGrupo, ".", NombreEsquema, NombreNormas);
       lookupArtifact(NombreNormas, Normas);
       focus(Normas);
       for (.member(I, Incumplidores)) {
           .concat("vencido(", NombreEsquema, ",", I, ")", Vencido);
           addFact(Vencido)[artifact_id(Normas)];
       };
       .length(Incumplidores, N);
       .wait(.count(incumplida(Normas, _, _), N));
       ?instante(Tau);
       for (incumplida(Normas, Ag, Objetivo)) {
           .print("Obligación incumplida en ", NombreEsquema, ": ", Ag, " no ha cumplido ", Objetivo);
           registrar(obligacion_incumplida, Tau);
       }.
+oblUnfulfilled(obligation(Ag, _, done(E, Objetivo, Ag), vencido(E, Ag)))[artifact_id(Normas)]
    <- +incumplida(Normas, Ag, Objetivo).
