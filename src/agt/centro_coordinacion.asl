// Centro de coordinación (solo variante centralizada): forma las coaliciones de la ronda con la
// estrategia configurada, comunica a cada unidad libre su asignación y solicita el reparto del valor.

{ include("mensajeria.asl") }
{ include("reparto.asl") }

// Todas las unidades de la zona han comunicado que están libres.
todas_libres :- unidades(N) & .count(libre(_), N).

!arrancar.

+!arrancar
    <- joinWorkspace(zona, _);
       lookupArtifact(config, Config);
       focus(Config);
       lookupArtifact(zona_catastrofe, Zona);
       focus(Zona);
       for (foco_activo(T)) {
           lookupArtifact(T, Tarea);
           focus(Tarea);
       };
       .wait(todas_libres);
       !formar_coaliciones.
-!arrancar[error_msg(M)]
    <- .print("No se ha podido completar la ronda: ", M);
       .stopMAS(0, 1).

+!formar_coaliciones
    <- ?estrategia(Estrategia);
       ?semilla(Semilla);
       ?instante(Tau);
       .findall(unidad(I, Cap, X, Y, Vel), libre(I) & unidad(I, Cap, X, Y, Vel), Unidades);
       .findall(foco(T, Req, X, Y, Dl, W), estado(T, pendiente) & foco(T, Req, X, Y, Dl, W), Focos);
       .findall([I, Cap, X, Y, Vel], .member(unidad(I, Cap, X, Y, Vel), Unidades), DatosUnidades);
       .findall([T, Req, X, Y, Dl, W], .member(foco(T, Req, X, Y, Dl, W), Focos), DatosFocos);
       abrirRonda(1, DatosUnidades, DatosFocos, Tau);
       rescate.csg.formar(Estrategia, Semilla, Unidades, Focos, Tau, Asignaciones, Tiempos);
       registrar(Tiempos);
       for (.member(asignacion(T, C), Asignaciones)) {
           !comunicar(T, C);
       };
       // Las unidades restantes también reciben respuesta: la esperan para dar por terminado el instante.
       for (libre(I) & not (.member(asignacion(_, C), Asignaciones) & .member([I, _], C))) {
           !enviar(I, tell, sin_foco);
       };
       !repartir_ronda(1, Asignaciones).

// El líder es el primer miembro. Se le nombra antes de darle su rol para que ya lo sepa al actuar.
+!comunicar(T, C)
    <- .print("Coalición para ", T, ": ", C);
       lookupArtifact(T, Tarea);
       asignar(C)[artifact_id(Tarea)];
       .nth(0, C, [Lider, _]);
       !enviar(Lider, tell, lider(T, C));
       for (.member([I, Rol], C)) {
           !enviar(I, achieve, adoptar_rol(T, Rol));
       }.
