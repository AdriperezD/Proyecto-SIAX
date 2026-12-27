// Grupos Moise de la organización de rescate.xml, que crea el lanzador en el artefacto organizacion.

nombre_grupo(T, Grupo) :- .concat("coalicion_", T, Grupo).
nombre_esquema(T, Esquema) :- .concat("atender_", T, Esquema).

// Crea el grupo de la coalición C, asignada al foco T, con tantos miembros de cada especialidad como tiene C,
// y su esquema atender_foco, del que el grupo se hace responsable cuando todos han adoptado su rol.
// Hay que crearlo antes de asignar el foco, porque sus miembros pueden adoptar su rol en cuanto se asigna.
+!crear_coalicion(T, C)
    <- lookupArtifact(organizacion, Org);
       ?nombre_grupo(T, Nombre);
       createGroup(Nombre, "Coalicion", Grupo)[artifact_id(Org)];
       for (.member(Rol, [sanitario, bombero, canino, excarcelacion, dron])) {
           .count(.member([_, Rol], C), N);
           setCardinality(role, Rol, N, N)[artifact_id(Grupo)];
       };
       ?nombre_esquema(T, NombreEsquema);
       createScheme(NombreEsquema, atender_foco, Esquema)[artifact_id(Org)];
       // Ningún objetivo se puede empezar hasta que se han comprometido todos los miembros.
       .length(C, Miembros);
       setCardinality(mission, m_desplazarse, Miembros, Miembros)[artifact_id(Esquema)];
       setCardinality(mission, m_intervenir, Miembros, Miembros)[artifact_id(Esquema)];
       addSchemeWhenFormationOk(NombreEsquema)[artifact_id(Grupo)].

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
       focus(Grupo);
       .wait(schemes([_])[artifact_id(Grupo)]);
       .concat(Nombre, ".", NombreEsquema, NombreNormas);
       lookupArtifact(NombreNormas, Normas);
       focus(Normas).
