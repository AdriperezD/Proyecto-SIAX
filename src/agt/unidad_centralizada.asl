// Unidad de rescate de la variante centralizada: el centro de coordinación decide su coalición.

{ include("unidad_comun.asl") }

!arrancar.

+!arrancar
    <- !entrar_en_zona;
       .my_name(Yo);
       !enviar(centro_coordinacion, tell, libre(Yo)).
-!arrancar[error_msg(M)] <- !abortar(M).

// No forma parte de ninguna coalición en esta ronda.
+sin_foco <- !terminar_instante.
