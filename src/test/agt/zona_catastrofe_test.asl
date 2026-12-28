// Comprueba lo que percibe un agente que se enfoca en el artefacto ZonaCatastrofe.

{ include("tester_agent.asl") }

@[test]
+!test_publica_la_zona_y_las_unidades
    <- makeArtifact(zona_catastrofe_test, "rescate.env.ZonaCatastrofe", [7, 3, polivalentes, 0, 1], Id);
       focus(Id);
       !assert_true(dimensiones(20, 20));
       !assert_true(instante(0));
       .count(unidad(_, _, _, _, _), N);
       !assert_equals(3, N);
       ?unidad(u1, Cap, X, Y, Vel);
       !assert_equals(5, .length(Cap));
       // Una especialidad principal en [4, 5] y el resto en [0, 2].
       .max(Cap, Principal);
       .min(Cap, Secundaria);
       !assert_between(Principal, 4, 5);
       !assert_between(Secundaria, 0, 2);
       .count(.member(C, Cap) & C >= 4, Principales);
       !assert_equals(1, Principales);
       !assert_between(X, 0, 19);
       !assert_between(Y, 0, 19);
       !assert_true(.member(Vel, [1, 2, 3])).
