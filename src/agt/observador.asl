// Agente observador (solo con grabar=true): anota en la Grabadora lo que publica la zona. No envía mensajes ni
// interviene en la simulación.
//
// Los planes son atómicos para que los sucesos se anoten en el orden en que se perciben. Solo usan los datos del
// propio suceso: al atenderlo, la creencia instante puede ser ya la de un momento posterior.

!arrancar.

+!arrancar
    <- joinWorkspace(zona, _);
       lookupArtifact(grabadora, Grabadora);
       focus(Grabadora);
       lookupArtifact(zona_catastrofe, Zona);
       focus(Zona).
-!arrancar[error_msg(M)] <- !abortar(M).

@dimensiones[atomic] +dimensiones(Ancho, Alto) <- !anotar(dimensiones(Ancho, Alto)).
@unidad[atomic] +unidad(I, Cap, X, Y, Vel) <- !anotar(unidad(I, Cap, X, Y, Vel)).
@instante[atomic] +instante(Tau) : Tau > 0 <- !anotar(instante(Tau)).
@ronda[atomic] +ronda(R, Tau) : R > 0 <- !anotar(ronda(R, Tau)).
@foco_activo[atomic] +foco_activo(T) <- !anotar(foco_activo(T)).
@coalicion[atomic] +coalicion_asignada(R, T, C) <- !anotar(coalicion_asignada(R, T, C)).
@averia[atomic] +averiada(I) <- !anotar(averiada(I)).
@fallida[atomic] +coalicion_fallida(R, T, Averiadas) <- !anotar(coalicion_fallida(R, T, Averiadas)).
@cierre[atomic] +cierre(T, Tau) <- !anotar(cierre(T, Tau)).

// Se han anotado todos los cierres. Las tareas se observan ahora, cuando su estado ya es final: un cambio que ocurre
// mientras un agente empieza a observar un artefacto se puede perder.
+grabacion(cerrada) <- !anotar_focos.

+!anotar_focos
    <- .findall(T, cierre(T, _), Focos);
       for (.member(T, Focos)) {
           lookupArtifact(T, Tarea);
           focus(Tarea);
           ?foco(T, Req, X, Y, Dl, W);
           ?estado(T, E);
           !anotar(foco(T, Req, X, Y, Dl, W, E));
       }.
-!anotar_focos[error_msg(M)] <- !abortar(M).

+!anotar(Suceso) <- anotar(Suceso).
-!anotar(_)[error_msg(M)] <- !abortar(M).

// Una grabación incompleta no sirve y el lanzador la esperaría para siempre.
+!abortar(M)
    <- .print("No se ha podido grabar la simulación: ", M);
       .stopMAS(0, 1).
