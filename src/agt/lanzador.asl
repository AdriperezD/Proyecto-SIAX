// Agente lanzador: lee la configuración publicada por el artefacto Configuracion y arranca el SMA.

!arrancar.

// En JaCaMo 1.3.1 los atributos join:/focus: del .jcm hacen fallar al agente,
// así que entra en la zona y se enfoca en config desde aquí.
+!arrancar
    <- joinWorkspace(zona, _);
       lookupArtifact(config, Id);
       focus(Id);
       !leer_configuracion.

+!leer_configuracion : error_config(M)
    <- .print("Configuración no válida: ", M);
       .stopMAS.

+!leer_configuracion
    :  variante(V) & estrategia(E) & semilla(S) & unidades(U) & focos(F)
    <- .print("Variante: ", V, ", estrategia: ", E, ", semilla: ", S, ", unidades: ", U, ", focos: ", F).
       // Aquí irá la creación de artefactos y agentes según la variante.

// Las propiedades observables aún no se han percibido: espera y reintenta.
+!leer_configuracion
    <- .wait(50);
       !leer_configuracion.
