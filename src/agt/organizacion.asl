// Grupos Moise de la organización de rescate.xml, que crea el lanzador en el artefacto organizacion.

nombre_grupo(T, Grupo) :- .concat("coalicion_", T, Grupo).

// Crea el grupo de la coalición C, asignada al foco T, con tantos miembros de cada especialidad como tiene C.
// Hay que crearlo antes de asignar el foco, porque sus miembros pueden adoptar su rol en cuanto se asigna.
+!crear_coalicion(T, C)
    <- lookupArtifact(organizacion, Org);
       ?nombre_grupo(T, Nombre);
       createGroup(Nombre, "Coalicion", Grupo)[artifact_id(Org)];
       for (.member(Rol, [sanitario, bombero, canino, excarcelacion, dron])) {
           .count(.member([_, Rol], C), N);
           setCardinality(role, Rol, N, N)[artifact_id(Grupo)];
       }.

+!adoptar_en_coalicion(T, Rol)
    <- ?nombre_grupo(T, Nombre);
       lookupArtifact(Nombre, Grupo);
       adoptRole(Rol)[artifact_id(Grupo)].
