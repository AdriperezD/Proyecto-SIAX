// Envío de mensajes entre agentes. Todos pasan por aquí para que el recolector los cuente y sume su
// tamaño: los bytes de su contenido escrito como término de Jason, que solo usa caracteres de un byte.

// Se registra antes de enviar: así el mensaje ya está contado cuando el destinatario reacciona a él y,
// por tanto, cuando termina la ejecución.
+!enviar(Destino, Fuerza, Contenido)
    <- .concat("", Contenido, Texto);
       .length(Texto, Bytes);
       ?instante(Tau);
       registrar(mensaje(Bytes), Tau);
       .send(Destino, Fuerza, Contenido).
