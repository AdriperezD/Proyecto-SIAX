// Unidad de rescate de la variante descentralizada: decide su coalición negociando con las demás.

{ include("unidad_comun.asl") }
{ include("contract_net.asl") }

!arrancar.

+!arrancar
    <- !entrar_en_zona;
       !terminar_instante.
-!arrancar[error_msg(M)] <- !abortar(M).

// Ninguna unidad libre termina el instante hasta que acaba toda la negociación, aunque ya esté comprometida,
// porque puede tener que responder a otros focos o volver a anunciar los suyos.
+!ofrecerse(R)
    <- ?ronda(R, Tau);
       for (foco_activo(T) & not foco(T, _, _, _, _, _)) {
           lookupArtifact(T, Tarea);
           focus(Tarea);
       };
       .wait(not (foco_activo(F) & not foco(F, _, _, _, _, _)));
       .findall(I, libre(R, I), Libres);
       !abrir_ronda(R, Tau, Libres);
       .my_name(Yo);
       .delete(Yo, Libres, Otras);
       !negociar_ronda(R, Tau, Otras);
       !incorporarse(R).
-!ofrecerse(_)[error_msg(M)] <- !abortar(M).

// La primera unidad libre guarda la situación de la ronda, necesaria para medir después su reparto.
+!abrir_ronda(R, Tau, Libres) : .my_name(Yo) & .min(Libres, Yo)
    <- .findall([I, Cap, X, Y, Vel], .member(I, Libres) & unidad(I, Cap, X, Y, Vel), Unidades);
       .findall([T, Req, X, Y, Dl, W], pendiente(R, Tau, T) & foco(T, Req, X, Y, Dl, W), Focos);
       .print("Ronda ", R, " en el instante ", Tau, ": ", .length(Unidades), " unidades libres y ", .length(Focos), " focos pendientes");
       abrirRonda(R, Unidades, Focos, Tau).
+!abrir_ronda(_, _, _).

// Lidera el iniciador o, si no forma parte de la coalición, su primer miembro.
+!incorporarse(R) : .my_name(Yo) & coalicion_asignada(R, T, C) & .member([Yo, Rol], C)
    <- if (iniciador(R, T, Yo) | (iniciador(R, T, I) & not .member([I, _], C) & .nth(0, C, [Yo, _]))) {
           +lider(R, T, C);
       };
       !olvidar_negociacion(R);
       !adoptar_rol(R, T, Rol).
+!incorporarse(R)
    <- !olvidar_negociacion(R);
       !terminar_instante.
