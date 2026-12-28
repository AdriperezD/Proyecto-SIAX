// Centro de coordinación (solo variante centralizada): forma las coaliciones de cada ronda con la
// estrategia configurada, comunica a cada unidad libre su asignación y solicita el reparto del valor.

{ include("mensajeria.asl") }
{ include("coaliciones.asl") }
{ include("reparto.asl") }
{ include("organizacion.asl") }

// Han respondido todas las unidades que no están ocupadas con un foco activo ni averiadas.
han_respondido(R, _) :-
    unidades(N) & .count(libre(_, R), Libres) & .count(no_disponible(_), NoDisponibles) &
    Libres + NoDisponibles == N.
// Si el tiempo ya ha avanzado, no había ninguna unidad libre: habría detenido el tiempo.
han_respondido(_, Tau) :- instante(Ahora) & Ahora > Tau.

!arrancar.

+!arrancar
    <- joinWorkspace(zona, _);
       lookupArtifact(config, Config);
       focus(Config);
       lookupArtifact(organizacion, Org);
       createGroup(coordinacion, "GrupoCoordinacion", Grupo)[artifact_id(Org)];
       adoptRole(coordinador)[artifact_id(Grupo)];
       lookupArtifact(zona_catastrofe, Zona);
       focus(Zona).
-!arrancar[error_msg(M)] <- !abortar(M).

+ronda(R, Tau) : R > 0 <- !atender_ronda(R, Tau).

// Las rondas pueden solaparse, porque el reparto de una espera a que se cierren sus focos.
+!atender_ronda(R, Tau)
    <- for (foco_activo(T) & not estado(T, _)) {
           lookupArtifact(T, Tarea);
           focus(Tarea);
       };
       .wait(not (foco_activo(T) & not estado(T, _)));
       .wait(han_respondido(R, Tau));
       !formar_coaliciones(R, Tau, Asignaciones);
       !repartir_ronda(R, Tau, Asignaciones).
-!atender_ronda(_, _)[error_msg(M)] <- !abortar(M).

+!formar_coaliciones(R, Tau, Asignaciones)
    <- ?estrategia(Estrategia);
       ?semilla(Semilla);
       .findall(unidad(I, Cap, X, Y, Vel), libre(I, R) & unidad(I, Cap, X, Y, Vel), Unidades);
       // Un foco cuyo plazo vence ahora ya no se puede asignar.
       .findall(foco(T, Req, X, Y, Dl, W), foco_activo(T) & estado(T, pendiente) & foco(T, Req, X, Y, Dl, W) & Dl > Tau, Focos);
       .print("Ronda ", R, " en el instante ", Tau, ": ", .length(Unidades), " unidades libres y ", .length(Focos), " focos pendientes");
       .findall([I, Cap, X, Y, Vel], .member(unidad(I, Cap, X, Y, Vel), Unidades), DatosUnidades);
       .findall([T, Req, X, Y, Dl, W], .member(foco(T, Req, X, Y, Dl, W), Focos), DatosFocos);
       abrirRonda(R, DatosUnidades, DatosFocos, Tau);
       // Una semilla por ronda, para que la estrategia aleatoria no repita su secuencia. Al sumar múltiplos
       // de 2^32 ninguna coincide con la de otra ronda ni con la de otra ejecución.
       rescate.csg.formar(Estrategia, Semilla + (R - 1) * 4294967296, Unidades, Focos, Tau, Asignaciones, Computo);
       registrar(Computo, Tau);
       for (.member(asignacion(T, C), Asignaciones)) {
           !comunicar(R, T, C);
       };
       // Las unidades restantes también reciben respuesta: la esperan para dar por terminado el instante.
       for (libre(I, R) & not (.member(asignacion(_, C), Asignaciones) & .member([I, _], C))) {
           !enviar(I, tell, sin_foco(R));
       }.

// El líder es el primer miembro. Se le nombra antes de darle su rol para que ya lo sepa al actuar.
+!comunicar(R, T, C)
    <- .print("Coalición para ", T, ": ", C);
       !crear_coalicion(R, T, C);
       lookupArtifact(T, Tarea);
       asignar(C)[artifact_id(Tarea)];
       !!supervisar_coalicion(R, T);
       .nth(0, C, [Lider, _]);
       !enviar(Lider, tell, lider(R, T, C));
       for (.member([I, Rol], C)) {
           !enviar(I, achieve, adoptar_rol(R, T, Rol));
       }.

// Sin el centro las unidades libres esperarían para siempre, así que un fallo detiene la ejecución.
+!abortar(M)
    <- .print("No se ha podido completar la ronda: ", M);
       .stopMAS(0, 1).
