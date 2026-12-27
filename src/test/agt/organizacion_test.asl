// Comprueba las reglas de la organización de rescate.xml. El propio agente de test hace de unidad.

{ include("tester_agent.asl") }
{ include("organizacion.asl") }

@[test]
+!test_una_unidad_adopta_un_solo_rol_de_especialidad
    <- !crear_grupo(org1, g1, "Coalicion", _, G);
       !falla_adoptar(especialista, G);
       adoptRole(sanitario)[artifact_id(G)];
       !falla_adoptar(bombero, G);
       adoptRole(lider)[artifact_id(G)];
       .my_name(Yo);
       .findall(R, play(Yo, R, g1), Roles);
       .sort(Roles, Ordenados);
       !assert_equals([lider, sanitario], Ordenados).

@[test]
+!test_la_composicion_de_la_coalicion_limita_los_roles
    <- !crear_grupo(org2, g2, "Coalicion", _, G);
       setCardinality(role, bombero, 0, 0)[artifact_id(G)];
       setCardinality(role, dron, 1, 1)[artifact_id(G)];
       !falla_adoptar(bombero, G);
       adoptRole(lider)[artifact_id(G)];
       !assert_true(formationStatus(nok)[artifact_id(G)]);
       adoptRole(dron)[artifact_id(G)];
       !assert_true(formationStatus(ok)[artifact_id(G)]).

@[test]
+!test_el_grupo_de_una_coalicion_tiene_su_composicion
    <- makeArtifact(organizacion, "ora4mas.nopl.OrgBoard", ["src/org/rescate.xml"], _);
       !crear_coalicion(1, t1, [[u1, dron]]);
       // Cada grupo tiene su propia composición, aunque compartan la especificación.
       !crear_coalicion(1, t2, [[u2, bombero], [u3, bombero]]);
       lookupArtifact("coalicion_t1_1", G);
       focus(G);
       !falla_adoptar(bombero, G);
       !adoptar_en_coalicion(1, t1, dron);
       !assert_true(formationStatus(nok)[artifact_id(G)]);
       !assert_true(schemes([])[artifact_id(G)]);
       !adoptar_en_coalicion(1, t1, lider);
       !assert_true(formationStatus(ok)[artifact_id(G)]);
       // Al completarse, el grupo se hace responsable del esquema.
       .wait(schemes([atender_t1_1])[artifact_id(G)], 2000);
       !assert_true(schemes([atender_t1_1])[artifact_id(G)]).

@[test]
+!test_solo_el_grupo_de_coordinacion_tiene_coordinador
    <- !crear_grupo(org3, g3, "GrupoCoordinacion", _, G);
       !falla_adoptar(lider, G);
       adoptRole(coordinador)[artifact_id(G)];
       !assert_true(formationStatus(ok)[artifact_id(G)]).

// Solo se incumple el objetivo en curso: ni el que ya se cumplió ni el que aún no se podía empezar.
@[test]
+!test_al_vencer_el_plazo_se_incumple_el_objetivo_en_curso
    <- !iniciar_esquema(org4, g4, s4, S, N);
       goalAchieved(desplazarse)[artifact_id(S)];
       .wait(exigido(s4, intervenir), 2000);
       !vencer(s4, N);
       .wait(incumplida(N, _, _), 2000);
       .wait(200);
       .findall(O, incumplida(N, _, O), Incumplidos);
       !assert_equals([intervenir], Incumplidos).

@[test]
+!test_un_foco_atendido_no_deja_incumplimientos
    <- !iniciar_esquema(org5, g5, s5, S, N);
       for (.member(O, [desplazarse, intervenir, informar])) {
           .wait(exigido(s5, O), 2000);
           goalAchieved(O)[artifact_id(S)];
       };
       !vencer(s5, N);
       .wait(200);
       !assert_false(incumplida(N, _, _)).

// Obligaciones de la norma plazo, que son las únicas cuyo plazo es vencido(S, A).
+obligation(Yo, _, done(S, O, Yo), vencido(S, Yo)) : .my_name(Yo) <- +exigido(S, O).

+!vencer(Esquema, Normas)
    <- .my_name(Yo);
       .concat("vencido(", Esquema, ",", Yo, ")", Vencido);
       addFact(Vencido)[artifact_id(Normas)].

// Cada test usa su propia organización, porque se ejecutan a la vez en el mismo workspace.
+!crear_grupo(NombreOrg, NombreGrupo, Tipo, Org, Grupo)
    <- makeArtifact(NombreOrg, "ora4mas.nopl.OrgBoard", ["src/org/rescate.xml"], Org);
       focus(Org);
       createGroup(NombreGrupo, Tipo, Grupo)[artifact_id(Org)];
       focus(Grupo).

// Coalición con este agente como líder y sanitario, comprometido con todas sus misiones.
+!iniciar_esquema(NombreOrg, NombreGrupo, NombreEsquema, Esquema, Normas)
    <- !crear_grupo(NombreOrg, NombreGrupo, "Coalicion", Org, Grupo);
       adoptRole(lider)[artifact_id(Grupo)];
       adoptRole(sanitario)[artifact_id(Grupo)];
       createScheme(NombreEsquema, atender_foco, Esquema)[artifact_id(Org)];
       focus(Esquema);
       addScheme(NombreEsquema)[artifact_id(Grupo)];
       .concat(NombreGrupo, ".", NombreEsquema, NombreNormas);
       lookupArtifact(NombreNormas, Normas);
       focus(Normas);
       for (.member(M, [m_desplazarse, m_intervenir, m_informar])) {
           commitMission(M)[artifact_id(Esquema)];
       }.

+!falla_adoptar(Rol, G)
    <- adoptRole(Rol)[artifact_id(G)];
       !assert_true(false).
-!falla_adoptar(_, _)[error(action_failed)] <- !assert_true(true).
