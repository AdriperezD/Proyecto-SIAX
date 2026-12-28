// Comprueba las operaciones de CalculadoraShapley con el derrumbe y la búsqueda del ejemplo de la memoria.

{ include("tester_agent.asl") }

@[test]
+!test_el_igualitario_no_es_estable_y_shapley_si
    <- !crear_calculadora(calculadora_ejemplo, C);
       !abrir_ronda(C);
       Coalicion = [[u3, sanitario], [u4, canino], [u5, excarcelacion]];
       repartir(1, Coalicion, t2, igualitario, 1, Iguales)[artifact_id(C)];
       comprobarNucleo(1, Iguales, EnNucleo1, Existe1, Unidades1, _)[artifact_id(C)];
       !assert_equals([false, true, 2], [EnNucleo1, Existe1, Unidades1]);
       repartir(1, Coalicion, t2, shapley, 1, Shapley)[artifact_id(C)];
       .length(Shapley, N);
       !assert_equals(3, N);
       !assert_true(.member([u4, X], Shapley) & X > 3.83 & X < 3.84);
       comprobarNucleo(1, Shapley, EnNucleo2, Existe2, Unidades2, Incentivo2)[artifact_id(C)];
       !assert_equals([true, true, 0, 0], [EnNucleo2, Existe2, Unidades2, Incentivo2]).

@[test]
+!test_mide_la_equidad_y_el_error_de_un_reparto
    <- !crear_calculadora(calculadora_medidas, C);
       !abrir_ronda(C);
       Coalicion = [[u3, sanitario], [u4, canino], [u5, excarcelacion]];
       calcularGini([[u3, 2], [u4, 2], [u5, 4]], G)[artifact_id(C)];
       !assert_true(G > 0.166 & G < 0.167);
       repartir(1, Coalicion, t2, shapley, 1, Exacto)[artifact_id(C)];
       calcularErrorShapley(1, Coalicion, t2, Exacto, E1)[artifact_id(C)];
       !assert_equals(0, E1);
       repartir(1, Coalicion, t2, igualitario, 1, Iguales)[artifact_id(C)];
       calcularErrorShapley(1, Coalicion, t2, Iguales, E2)[artifact_id(C)];
       // (7/3 + 7/6 + 7/6) / 3 unidades / valor 8.
       !assert_true(E2 > 0.194 & E2 < 0.195).

@[test]
+!test_el_gini_no_admite_pagos_negativos
    <- !crear_calculadora(calculadora_negativos, C);
       calcularGini([[u3, -1], [u4, 9]], _)[artifact_id(C)];
       !assert_true(false).
-!test_el_gini_no_admite_pagos_negativos[error(action_failed)] <- !assert_true(true).

@[test]
+!test_no_se_reparte_sin_haber_abierto_la_ronda
    <- !crear_calculadora(calculadora_sin_ronda, C);
       !falla_repartir([[u3, sanitario]], t2, C).

@[test]
+!test_rechaza_focos_y_unidades_que_no_estaban_en_la_ronda
    <- !crear_calculadora(calculadora_desconocidos, C);
       !abrir_ronda(C);
       !falla_repartir([[u3, sanitario]], t9, C);
       !falla_repartir([[u9, sanitario]], t2, C).

@[test]
+!test_comprueba_la_estabilidad_interna_de_una_coalicion
    <- !crear_calculadora(calculadora_interna, C);
       !abrir_ronda(C);
       Coalicion = [[u3, sanitario], [u4, canino], [u5, excarcelacion]];
       repartir(1, Coalicion, t2, igualitario, 1, Iguales)[artifact_id(C)];
       comprobarNucleoInterno(1, Coalicion, t2, Iguales, Interno1)[artifact_id(C)];
       repartir(1, Coalicion, t2, shapley, 1, Shapley)[artifact_id(C)];
       comprobarNucleoInterno(1, Coalicion, t2, Shapley, Interno2)[artifact_id(C)];
       !assert_equals([false, true], [Interno1, Interno2]).

// La ronda 2 se abre con los focos de la 1 todavía asignados: ambas se reparten con su propia situación.
@[test]
+!test_abrir_otra_ronda_no_altera_la_anterior
    <- !crear_calculadora(calculadora_solapada, C);
       !abrir_ronda(C);
       abrirRonda(2, [[u1, [2, 0, 0, 0, 0], 0, 0, 1]], [[t4, [1, 0, 0, 0, 0], 0, 0, 9, 5]], 3)[artifact_id(C)];
       repartir(1, [[u4, canino], [u5, excarcelacion]], t3, igualitario, 1, Pagos1)[artifact_id(C)];
       !assert_equals([[u4, 3.5], [u5, 3.5]], Pagos1);
       repartir(2, [[u1, sanitario]], t4, igualitario, 1, Pagos2)[artifact_id(C)];
       !assert_equals([[u1, 5]], Pagos2).

// t2 y t3 comparten unidades: solo se puede atender uno, y el óptimo es el de más valor.
@[test]
+!test_calcula_el_optimo_de_cada_ronda
    <- !crear_calculadora(calculadora_optimo, C);
       !abrir_ronda(C);
       calcularOptimo(1, Calculado, Optimo)[artifact_id(C)];
       !assert_equals([true, 8], [Calculado, Optimo]);
       // En una ronda que nadie ha abierto no había unidades libres.
       calcularOptimo(2, Calculado2, Optimo2)[artifact_id(C)];
       !assert_equals([true, 0], [Calculado2, Optimo2]).

+!crear_calculadora(Nombre, C)
    <- makeArtifact(Nombre, "rescate.env.CalculadoraShapley", [1], C).

+!abrir_ronda(C)
    <- abrirRonda(1, [[u3, [2, 0, 0, 0, 0], 9, 7, 1], [u4, [0, 0, 2, 0, 0], 8, 9, 1], [u5, [0, 0, 0, 3, 0], 9, 8, 1]],
                  [[t2, [1, 0, 1, 2, 0], 9, 9, 4, 8], [t3, [0, 0, 1, 1, 0], 8, 8, 4, 7]], 0)[artifact_id(C)].

+!falla_repartir(Coalicion, T, C)
    <- repartir(1, Coalicion, T, igualitario, 1, _)[artifact_id(C)];
       !assert_true(false).
-!falla_repartir(_, _, _)[error(action_failed)] <- !assert_true(true).
