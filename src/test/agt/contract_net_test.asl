// Comprueba las reglas con las que cada unidad deduce por su cuenta quién participa en la negociación.

{ include("tester_agent.asl") }
{ include("contract_net.asl") }

unidad(u1, [2, 0, 0, 0, 0], 0, 0, 1).
unidad(u2, [0, 3, 0, 0, 0], 5, 5, 1).
unidad(u3, [1, 1, 0, 0, 0], 4, 6, 1).
unidad(u4, [0, 0, 4, 0, 0], 5, 5, 1).

foco_activo(t1).
foco_activo(t2).
foco_activo(t3).
foco_activo(t4).
foco(t1, [1, 0, 0, 0, 0], 1, 1, 9, 5).
foco(t2, [0, 2, 0, 0, 0], 5, 6, 9, 5).
foco(t3, [0, 0, 0, 1, 0], 5, 5, 9, 5).
foco(t4, [0, 0, 1, 0, 0], 5, 5, 4, 5).

// u1 atiende t1 desde la ronda 1; en la 2 se acaba de asignar t2 a u3. El foco t0, de u2, ya está cerrado.
coalicion_asignada(1, t0, [[u2, bombero]]).
coalicion_asignada(1, t1, [[u1, sanitario]]).
coalicion_asignada(2, t2, [[u3, bombero]]).

@[test]
+!test_participan_las_unidades_y_los_focos_libres_al_abrirse_la_ronda
    <- .findall(I, libre(2, I), Libres);
       !assert_equals([u2, u3, u4], Libres);
       .findall(T, pendiente(2, 4, T), Focos);
       !assert_equals([t2, t3], Focos).

// u2 y u3 están a la misma distancia de t2; u4 está más cerca que u3, pero no aporta nada.
@[test]
+!test_el_iniciador_es_la_unidad_libre_mas_cercana_que_aporta
    <- !assert_true(iniciador(2, t2, u2));
       .findall(I, iniciador(2, t1, I), DeT1);
       !assert_equals([u3], DeT1);
       .findall(I, iniciador(2, t3, I), DeT3);
       !assert_equals([], DeT3).
