// Agente lanzador: lee la configuración publicada por el artefacto Configuracion y arranca el SMA.

{ include("reparto.asl") }

!arrancar.

// En JaCaMo 1.3.1 los atributos join:/focus: del .jcm hacen fallar al agente,
// así que entra en la zona y se enfoca en config desde aquí.
+!arrancar
    <- joinWorkspace(zona, _);
       lookupArtifact(config, Id);
       focus(Id);
       !leer_configuracion.

// Termina con código de salida 1 para que un script de experimentos detecte el fallo.
+!leer_configuracion : error_config(M)
    <- .print("Configuración no válida: ", M);
       .stopMAS(0, 1).

+!leer_configuracion
    :  variante(V) & estrategia(E) & reparto(R) & permutaciones(M) & heterogeneidad(H) & semilla(S) & unidades(U) & focos(F) & fallos(P) & holgura(G) & grabar(Grabar)
    <- .print("Variante: ", V, ", estrategia: ", E, ", reparto: ", R, ", heterogeneidad: ", H, ", semilla: ", S, ", unidades: ", U, ", focos: ", F, ", fallos: ", P, ", holgura: ", G);
       makeArtifact(recolector, "rescate.env.Recolector", [E, R, M, H, S, U, F, P, G], Recolector);
       focus(Recolector);
       makeArtifact(calculadora, "rescate.env.CalculadoraShapley", [S], _);
       makeArtifact(organizacion, "ora4mas.nopl.OrgBoard", ["src/org/rescate.xml"], Organizacion);
       focus(Organizacion);
       makeArtifact(zona_catastrofe, "rescate.env.ZonaCatastrofe", [S, U, H, P, G], Zona);
       focus(Zona);
       !preparar_grabacion(Grabar, [E, R, M, H, S, U, F, P, G]);
       programarFocos(F);
       !crear_agentes(V).

// Las propiedades observables aún no se han percibido: espera y reintenta.
+!leer_configuracion
    <- .wait(50);
       !leer_configuracion.

// Con grabar=true, un observador anota en la Grabadora lo que ocurre, para repetirlo después en un HTML. Las unidades
// no se crean hasta que observa la zona, para que no se pierda ningún suceso.
+!preparar_grabacion(false, _).
+!preparar_grabacion(true, Configuracion)
    <- makeArtifact(grabadora, "rescate.env.Grabadora", Configuracion, Grabadora);
       focus(Grabadora);
       .create_agent(observador, "observador.asl");
       .wait(grabacion(observando)).

// El coordinador se crea primero porque las unidades le escriben al abrirse la primera ronda.
+!crear_agentes(centralizada)
    <- .create_agent(centro_coordinacion, "centro_coordinacion.asl");
       for (unidad(I, _, _, _, _)) {
           .create_agent(I, "unidad_centralizada.asl");
       }.
+!crear_agentes(descentralizada)
    <- for (unidad(I, _, _, _, _)) {
           .create_agent(I, "unidad_descentralizada.asl");
       }.

+ronda(R, Tau) : R > 0
    <- +apertura(R, Tau);
       !solicitar_reparto(R, Tau).

// Sin coordinador, el reparto de cada ronda lo solicita este agente, que no interviene en la negociación. Las
// coaliciones ya están formadas cuando avanza el tiempo.
+!solicitar_reparto(R, Tau) : variante(descentralizada)
    <- .wait(instante(Ahora) & Ahora > Tau);
       .findall(asignacion(T, C), coalicion_asignada(R, T, C), Asignaciones);
       for (.member(asignacion(T, _), Asignaciones)) {
           lookupArtifact(T, Tarea);
           focus(Tarea);
       };
       !repartir_ronda(R, Tau, Asignaciones).
+!solicitar_reparto(_, _).

// La ejecución termina cuando no queda ningún foco activo ni por aparecer.
// Atómico: los cierres pendientes no se evalúan hasta que consta que ha terminado.
@fin[atomic]
-foco_activo(_) : not foco_activo(_) & focos_por_aparecer(0) & not terminada
    <- +terminada;
       !!terminar.

+!terminar
    <- ?focos(F);
       // Observa las tareas ahora, cuando todas existen y su estado ya es final.
       for (.range(K, 1, F)) {
           .concat("t", K, T);
           lookupArtifact(T, Tarea);
           focus(Tarea);
       };
       .wait(.count(estado(_, _), F));
       // El reparto de cada ronda se hace después de cerrarse sus focos y también se exporta.
       ?ronda(UltimaRonda, _);
       .wait(rondas(UltimaRonda));
       // Al disolverse una coalición ya se han registrado sus obligaciones incumplidas.
       .wait(not (group(G, _, _) & G \== coordinacion));
       .findall([T, E], estado(T, E), Estados);
       .print("Simulación terminada tras ", UltimaRonda, " rondas: ", Estados);
       // Lo registra este agente, y no quien atiende, para que esté completo antes de exportar.
       for (estado(T, E) & foco(T, _, _, _, _, W) & cierre(T, Tau)) {
           registrar(foco_cerrado(E, W), Tau);
       };
       // Se calcula al final, cuando ninguna estrategia está midiendo su tiempo de cómputo.
       for (.range(Ronda, 1, UltimaRonda)) {
           !medir_calidad(Ronda);
       };
       ?estrategia(Estrategia);
       ?reparto(R);
       ?permutaciones(M);
       ?heterogeneidad(H);
       ?semilla(S);
       ?unidades(U);
       ?fallos(P);
       ?holgura(Holgura);
       .concat("resultados/", Estrategia, "_", R, "_", H, "_s", S, "_u", U, "_f", F, "_m", M, "_p", P, "_h", Holgura, ".csv", Fichero);
       exportar(Fichero);
       .print("Métricas exportadas a ", Fichero);
       !guardar_repeticion(Fichero);
       .stopMAS.
-!terminar[error_msg(M)]
    <- .print("No se han podido exportar los resultados: ", M);
       .stopMAS(0, 1).

+!guardar_repeticion(Fichero) : grabar(true)
    <- .wait(grabacion(completa));
       escribirRepeticion(Fichero, Repeticion);
       .print("Repetición guardada en ", Repeticion).
+!guardar_repeticion(_).

// Compara el valor de los focos asignados en la ronda R con el óptimo de esa ronda. Cuentan aunque después se averíe
// alguna unidad, porque se mide la calidad de las coaliciones formadas.
+!medir_calidad(R)
    <- ?apertura(R, Tau);
       calcularOptimo(R, Calculado, Optimo);
       .findall(W, coalicion_asignada(R, T, _) & foco(T, _, _, _, _, W), Valores);
       !registrar_calidad(R, Tau, math.sum(Valores), Calculado, Optimo).

+!registrar_calidad(R, Tau, Valor, true, Optimo)
    <- .print("Ronda ", R, ": valor asignado ", Valor, " de un óptimo de ", Optimo);
       registrar(optimo_ronda(Valor, Optimo), Tau).
+!registrar_calidad(R, Tau, _, false, _)
    <- .print("Ronda ", R, ": el óptimo exige demasiado cómputo");
       registrar(optimo_no_calculado, Tau).
