// Comprueba la disolución de las coaliciones. El propio agente de test crea la coalición y es su único miembro,
// y su propio estado(T, E) hace de propiedad de la tarea.

{ include("tester_agent.asl") }
{ include("organizacion.asl") }

@[test]
+!test_la_coalicion_se_disuelve_y_registra_lo_incumplido
    <- // Workspace propio, porque el código usa el único recolector y la única organización que hay en él.
       createWorkspace(disolucion);
       joinWorkspace(disolucion, _);
       makeArtifact(organizacion, "ora4mas.nopl.OrgBoard", ["src/org/rescate.xml"], Org);
       focus(Org);
       makeArtifact(recolector, "rescate.env.Recolector", [voraz, igualitario, 1000, polivalentes, 1, 8, 3], R);
       focus(R);
       // Foco resuelto: no se incumple nada.
       !formar(t1);
       !lograr(t1, desplazarse);
       !lograr(t1, intervenir);
       +estado(t1, resuelto);
       !lograr(t1, informar);
       !abandonar_coalicion(t1);
       .wait(not group(_, _, _), 2000);
       !assert_true(obligaciones_incumplidas(0));
       // Foco caducado mientras se interviene: solo se incumple intervenir.
       !formar(t2);
       !lograr(t2, desplazarse);
       .wait(obligation(_, _, done(_, intervenir, _), vencido(_)), 2000);
       +estado(t2, caducado);
       !abandonar_coalicion(t2);
       .wait(not group(_, _, _), 2000);
       !assert_true(obligaciones_incumplidas(1)).

+!formar(T)
    <- .my_name(Yo);
       !crear_coalicion(T, [[Yo, dron]]);
       !!supervisar_coalicion(T);
       !adoptar_en_coalicion(T, dron);
       !adoptar_en_coalicion(T, lider);
       !observar_obligaciones(T);
       ?nombre_esquema(T, Nombre);
       lookupArtifact(Nombre, Esquema);
       for (.member(M, [m_desplazarse, m_intervenir, m_informar])) {
           commitMission(M)[artifact_id(Esquema)];
       }.

+!lograr(T, Objetivo)
    <- .wait(obligation(_, _, done(_, Objetivo, _), vencido(_)), 2000);
       ?nombre_esquema(T, Nombre);
       lookupArtifact(Nombre, Esquema);
       goalAchieved(Objetivo)[artifact_id(Esquema)].

+!abortar(M)
    <- .print(M);
       !assert_true(false).
