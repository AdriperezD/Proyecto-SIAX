// Unidad de rescate de la variante centralizada: el centro de coordinación decide su coalición.

{ include("unidad_comun.asl") }

!arrancar.

+!arrancar
    <- !entrar_en_zona;
       .my_name(Yo);
       .send(centro_coordinacion, tell, libre(Yo)).

// No forma parte de ninguna coalición en esta ronda.
+sin_foco <- !terminar_instante.
