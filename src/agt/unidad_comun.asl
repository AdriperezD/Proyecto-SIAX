// Comportamiento de la unidad de rescate común a las dos variantes, a partir de que conoce su
// asignación. En cada instante actúa si le corresponde y avisa a la zona de que ha terminado. Cada variante
// define ofrecerse(R), con lo que hace una unidad libre al abrirse la ronda R.

{ include("mensajeria.asl") }
{ include("organizacion.asl") }

// Está ocupada mientras siga activo un foco que se le haya asignado. La zona retira foco_activo antes de
// publicar la ronda siguiente, así que al abrirse una ronda no se confunde con los focos ya cerrados.
ocupada :- asignada(T) & foco_activo(T).

// Todos los miembros de la coalición están en la casilla (X, Y).
han_llegado([], _, _).
han_llegado([[I, _] | Resto], X, Y) :- unidad(I, _, X, Y, _) & han_llegado(Resto, X, Y).

+!entrar_en_zona
    <- joinWorkspace(zona, _);
       lookupArtifact(zona_catastrofe, Zona);
       focus(Zona).

+!adoptar_rol(T, Rol)
    <- +asignada(T);
       !adoptar_en_coalicion(T, Rol);
       if (lider(T, _)) {
           !adoptar_en_coalicion(T, lider);
       };
       lookupArtifact(T, Tarea);
       focus(Tarea);
       ?foco(T, _, X, Y, _, _);
       .my_name(Yo);
       moverUnidad(Yo, X, Y);
       .print("Sale hacia ", T, " en (", X, ", ", Y, ") como ", Rol);
       !terminar_instante.
-!adoptar_rol(T, _)[error_msg(M)] <- !abortar(M).

// En el instante 0 la unidad termina al entrar en la zona, no aquí.
+instante(Tau) : Tau > 0
    <- !atender_foco;
       !terminar_instante.

// La zona espera a que todas las unidades terminen también la ronda. Las libres lo hacen al recibir
// respuesta, de modo que el tiempo no avanza mientras se forman las coaliciones.
+ronda(R, _) : R > 0 & ocupada <- !terminar_instante.
+ronda(R, _) : R > 0 <- !ofrecerse(R).

// El líder atiende el foco cuando ha llegado toda la coalición.
+!atender_foco
    :  lider(T, C) & estado(T, asignado) & foco(T, _, X, Y, _, _) & han_llegado(C, X, Y)
    <- lookupArtifact(T, Tarea);
       atender(C)[artifact_id(Tarea)];
       ?estado(T, E);
       ?instante(Tau);
       .print("Atendido ", T, " en el instante ", Tau, ": ", E).
+!atender_foco.
-!atender_foco[error_msg(M)] <- !abortar(M).

+!terminar_instante
    <- .my_name(Yo);
       avanzarTiempo(Yo).
-!terminar_instante[error_msg(M)] <- !abortar(M).

// Sin esta unidad el tiempo no avanzaría, así que un fallo del programa detiene la ejecución.
+!abortar(M)
    <- .print("Error en la unidad: ", M);
       .stopMAS(0, 1).
