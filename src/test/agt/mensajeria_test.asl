// Comprueba que cada mensaje enviado se cuenta junto con su tamaño.

{ include("tester_agent.asl") }
{ include("mensajeria.asl") }

@[test]
+!test_enviar_registra_el_mensaje_y_los_bytes_de_su_contenido
    <- // Workspace propio, porque el código usa el único recolector que hay en él.
       createWorkspace(mensajeria);
       joinWorkspace(mensajeria, _);
       makeArtifact(recolector, "rescate.env.Recolector", [voraz, igualitario, 1000, polivalentes, 1, 8, 3, 0, 1], R);
       focus(R);
       +instante(0);
       .my_name(Yo);
       // Como término ocupa 26 bytes: aceptada(1,2,t3,sanitario).
       !enviar(Yo, tell, aceptada(1, 2, t3, sanitario));
       // Las listas y los números con decimales se escriben completos (25 bytes): prueba([[u1,2.5],[u2,0]]).
       !enviar(Yo, tell, prueba([[u1, 2.5], [u2, 0]]));
       consultar(mensajes, Mensajes);
       !assert_equals(2, Mensajes);
       consultar(bytes_mensajes, Bytes);
       !assert_equals(51, Bytes);
       .wait(aceptada(1, 2, t3, sanitario), 2000);
       !assert_true(prueba([[u1, 2.5], [u2, 0]])).
