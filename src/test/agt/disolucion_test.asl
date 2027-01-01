// Comprueba la disolución de las coaliciones. El propio agente de test crea la coalición y es su único miembro,
// y sus propios estado(T, E) e instante(Tau) hacen de propiedades de la tarea y de la zona.

{ include("tester_agent.asl") }
{ include("organizacion.asl") }

@[test]
+!test_la_coalicion_se_disuelve_y_registra_lo_incumplido
    <- // Workspace propio, porque el código usa el único recolector y la única organización que hay en él.
       createWorkspace(disolucion);
       joinWorkspace(disolucion, _);
       makeArtifact(organizacion, "ora4mas.nopl.OrgBoard", ["src/org/rescate.xml"], Org);
       focus(Org);
       makeArtifact(recolector, "rescate.env.Recolector", [voraz, igualitario, 1000, polivalentes, 1, 8, 3, 0, 1], R);
       focus(R);
       +instante(0);
       // Foco resuelto: no se incumple nada.
       !formar(t1);
       !lograr(t1, desplazarse);
       !lograr(t1, intervenir);
       +estado(t1, resuelto);
       !lograr(t1, informar);
       !abandonar_coalicion(1, t1);
       .wait(not group(_, _, _), 2000);
       !comprobar_incumplidas(0);
       // Foco caducado mientras se interviene: solo se incumple intervenir.
       !formar(t2);
       !lograr(t2, desplazarse);
       .wait(obligation(_, _, done(_, intervenir, _), vencido(_, _)), 2000);
       +estado(t2, caducado);
       !abandonar_coalicion(1, t2);
       .wait(not group(_, _, _), 2000);
       !comprobar_incumplidas(1);
       // Coalición disuelta de camino porque se ha averiado: incumple desplazarse.
       .my_name(Yo);
       !formar(t3);
       !disolver_de_camino(t3, [Yo]);
       !comprobar_incumplidas(2);
       // Si la averiada es otra, no incumple nada aunque tampoco haya llegado.
       !formar(t4);
       !disolver_de_camino(t4, []);
       !comprobar_incumplidas(2).

+!comprobar_incumplidas(N)
    <- consultar(obligaciones_incumplidas, Incumplidas);
       !assert_equals(N, Incumplidas).

+!disolver_de_camino(T, Averiadas)
    <- .wait(obligation(_, _, done(_, desplazarse, _), vencido(_, _)), 2000);
       +coalicion_fallida(1, T, Averiadas);
       !abandonar_coalicion(1, T);
       .wait(not group(_, _, _), 2000).

+!formar(T)
    <- .my_name(Yo);
       !crear_coalicion(1, T, [[Yo, dron]]);
       !!supervisar_coalicion(1, T);
       !adoptar_en_coalicion(1, T, dron);
       !adoptar_en_coalicion(1, T, lider);
       !observar_obligaciones(1, T);
       ?nombre_esquema(1, T, Nombre);
       lookupArtifact(Nombre, Esquema);
       for (.member(M, [m_desplazarse, m_intervenir, m_informar])) {
           commitMission(M)[artifact_id(Esquema)];
       }.

+!lograr(T, Objetivo)
    <- .wait(obligation(_, _, done(_, Objetivo, _), vencido(_, _)), 2000);
       ?nombre_esquema(1, T, Nombre);
       lookupArtifact(Nombre, Esquema);
       goalAchieved(Objetivo)[artifact_id(Esquema)].

+!abortar(M)
    <- .print(M);
       !assert_true(false).
