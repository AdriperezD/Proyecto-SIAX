// Envío de mensajes entre agentes. Todos pasan por aquí para que el recolector los cuente.

// Se registra antes de enviar: así el mensaje ya está contado cuando el destinatario reacciona a él y,
// por tanto, cuando termina la ejecución.
+!enviar(Destino, Fuerza, Contenido)
    <- registrar(mensaje);
       .send(Destino, Fuerza, Contenido).
