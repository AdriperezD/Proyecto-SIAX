// Unidad de rescate de la variante centralizada: el centro de coordinación decide su coalición.

{ include("unidad_comun.asl") }

!arrancar.

+!arrancar
    <- !entrar_en_zona;
       !terminar_instante.
-!arrancar[error_msg(M)] <- !abortar(M).

+!ofrecerse(R)
    <- .my_name(Yo);
       !enviar(centro_coordinacion, tell, libre(Yo, R)).
-!ofrecerse(_)[error_msg(M)] <- !abortar(M).

// No forma parte de ninguna coalición con foco en esta ronda, así que sigue libre.
+sin_foco(_) <- !terminar_instante.
