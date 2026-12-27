// Contract Net adaptado a coaliciones: las unidades libres de una ronda negocian entre ellas qué coalición
// atiende cada foco pendiente. Cada foco tiene un iniciador, que lo anuncia y elige entre las propuestas.
//
// La negociación avanza por vueltas. En la vuelta K todas responden a los focos anunciados, los iniciadores
// eligen y cada unidad confirma como mucho a uno. Un foco al que renuncia alguna elegida se vuelve a anunciar
// en la vuelta K + 1. En cada vuelta el foco elegido de más valor consigue todas sus unidades, así que siempre
// termina. Cada paso espera a todas las respuestas, de modo que el resultado no depende de en qué orden
// lleguen los mensajes.

// La unidad con capacidades Cap puede desempeñar algún rol que requiere Req.
aporta([Q | _], [C | _]) :- Q > 0 & C > 0.
aporta([_ | Req], [_ | Cap]) :- aporta(Req, Cap).

// Unidades libres A^r y focos pendientes T^r de la ronda R. Solo miran las coaliciones de rondas anteriores,
// para que no cambien mientras se negocia.
libre(R, I) :-
    unidad(I, _, _, _, _) &
    not (coalicion_asignada(R1, T, C) & R1 < R & foco_activo(T) & .member([I, _], C)).
pendiente(R, Tau, T) :-
    foco_activo(T) & foco(T, _, _, _, Dl, _) & Dl > Tau &
    not (coalicion_asignada(R1, T, _) & R1 < R).

// El iniciador es la unidad libre más cercana al foco que aporta algo; a igual distancia, la de menor id.
// Todas las unidades deducen el mismo. No hay ninguno si nadie aporta nada.
iniciador(R, T, I) :-
    foco(T, Req, X, Y, _, _) &
    .findall([D, J], libre(R, J) & unidad(J, Cap, XJ, YJ, _) & aporta(Req, Cap) &
                     D = math.abs(X - XJ) + math.abs(Y - YJ), Candidatas) &
    Candidatas \== [] & .min(Candidatas, [_, I]).

// Esta unidad forma parte de una coalición de la ronda R.
comprometida(R) :- .my_name(Yo) & coalicion_asignada(R, _, C) & .member([Yo, _], C).

// El iniciador del foco T ya tiene la respuesta al anuncio de las N unidades libres, incluida la suya.
han_contestado(R, K, T, N) :-
    .count(propuesta(R, K, T, _), Si) & .count(sin_propuesta(R, K, T, _), No) & Si + No == N.

// Las N unidades elegidas para el foco T han confirmado o han renunciado.
han_decidido(R, K, T, N) :-
    .count(confirma(R, K, T, _), Si) & .count(renuncia(R, K, T, _), No) & Si + No == N.

// El iniciador del foco T ya ha contestado a la propuesta de esta unidad.
contestada(R, K, T) :- aceptada(R, K, T, _).
contestada(R, K, T) :- rechazada(R, K, T).
contestada(R, K, T) :- desierto(R, K, T).

// Se conoce el resultado de la vuelta K para el foco: asignado, sin coalición posible o anunciado otra vez.
concluido(R, _, foco(T, _, _, _, _, _)) :- coalicion_asignada(R, T, _).
concluido(R, K, foco(T, _, _, _, _, _)) :- desierto(R, K, T).
concluido(R, K, Foco) :- cfp(R, K + 1, Foco).

// Negocia los focos de la ronda R con las demás unidades libres. Al terminar, coalicion_asignada(R, T, C)
// recoge las coaliciones formadas.
+!negociar_ronda(R, Tau, Otras)
    <- .my_name(Yo);
       .findall(foco(T, Req, X, Y, Dl, W),
                pendiente(R, Tau, T) & foco(T, Req, X, Y, Dl, W) & iniciador(R, T, _), Focos);
       for (.member(foco(T, Req, X, Y, Dl, W), Focos) & iniciador(R, T, Yo)) {
           !anunciar(R, 1, foco(T, Req, X, Y, Dl, W), Otras);
       };
       .wait(not (.member(F, Focos) & not cfp(R, 1, F)));
       !negociar(R, 1, Tau, Focos, Otras).

+!negociar(_, _, _, [], _).
+!negociar(R, K, Tau, Focos, Otras)
    <- .findall(F, .member(F, Focos) & cfp(R, K, F)[source(self)], Propios);
       for (.member(F, Focos)) { !responder(R, K, F); };
       for (.member(F, Propios)) { !seleccionar(R, K, Tau, F, Otras); };
       !elegir(R, K, Focos);
       for (.member(F, Propios)) { !concluir(R, K, F, Otras); };
       .wait(not (.member(F, Focos) & not concluido(R, K, F)));
       .findall(F, .member(F, Focos) & cfp(R, K + 1, F), Siguientes);
       !negociar(R, K + 1, Tau, Siguientes, Otras).

+!anunciar(R, K, Foco, Otras)
    <- +cfp(R, K, Foco);
       for (.member(I, Otras)) { !enviar(I, tell, cfp(R, K, Foco)); }.

// La propuesta lleva las capacidades, la posición y la velocidad: con ellas el iniciador conoce los roles que
// ofrece la unidad y cuándo llegaría (eq-llegada).
+!responder(R, K, foco(T, Req, X, Y, Dl, W))
    :  not comprometida(R) & .my_name(Yo) & unidad(Yo, Cap, XU, YU, Vel) & aporta(Req, Cap)
    <- ?cfp(R, K, foco(T, Req, X, Y, Dl, W))[source(Iniciador)];
       +propuesta_enviada(R, K, T);
       !decir(Iniciador, propuesta(R, K, T, unidad(Yo, Cap, XU, YU, Vel))).
+!responder(R, K, foco(T, Req, X, Y, Dl, W))
    <- ?cfp(R, K, foco(T, Req, X, Y, Dl, W))[source(Iniciador)];
       .my_name(Yo);
       !decir(Iniciador, sin_propuesta(R, K, T, Yo)).

// El iniciador elige con el mismo criterio que la estrategia voraz, pero solo entre quienes le han propuesto y
// sin conocer los demás focos.
+!seleccionar(R, K, Tau, foco(T, Req, X, Y, Dl, W), Otras)
    <- .length(Otras, N);
       .wait(han_contestado(R, K, T, N + 1));
       .findall(U, propuesta(R, K, T, U), Unidades);
       rescate.csg.formar(voraz, 0, Unidades, [foco(T, Req, X, Y, Dl, W)], Tau, Asignaciones, Tiempos);
       registrar(Tiempos);
       !comunicar_seleccion(R, K, T, Asignaciones, Otras).

// Sin coalición factible, tampoco la habrá en las vueltas siguientes, con menos unidades. Se avisa a todas,
// porque necesitan saber que el foco no se volverá a anunciar.
+!comunicar_seleccion(R, K, T, [], Otras)
    <- +desierto(R, K, T);
       for (.member(I, Otras)) { !enviar(I, tell, desierto(R, K, T)); }.
+!comunicar_seleccion(R, K, T, [asignacion(T, C)], _)
    <- +seleccion(R, K, T, C);
       for (propuesta(R, K, T, unidad(I, _, _, _, _))) {
           if (.member([I, Rol], C)) {
               !decir(I, aceptada(R, K, T, Rol));
           } else {
               !decir(I, rechazada(R, K, T));
           };
       }.

// Solo puede comprometerse con un foco: confirma el de más valor y, a igual valor, el de menor id.
+!elegir(R, K, Focos)
    <- .wait(not (propuesta_enviada(R, K, T) & not contestada(R, K, T)));
       .findall([V, T], .member(foco(T, _, _, _, _, W), Focos) & aceptada(R, K, T, _) & V = -W, Aceptadas);
       !confirmar(R, K, Aceptadas).

+!confirmar(_, _, []).
+!confirmar(R, K, Aceptadas)
    <- .my_name(Yo);
       .min(Aceptadas, [_, Mejor]);
       for (.member([_, T], Aceptadas) & cfp(R, K, foco(T, _, _, _, _, _))[source(Iniciador)]) {
           if (T == Mejor) {
               !decir(Iniciador, confirma(R, K, T, Yo));
           } else {
               !decir(Iniciador, renuncia(R, K, T, Yo));
           };
       }.

// Si confirman todas, se asigna el foco. Si no, volver a anunciarlo libera a las que habían confirmado.
+!concluir(R, K, foco(T, Req, X, Y, Dl, W), Otras) : seleccion(R, K, T, C)
    <- .length(C, N);
       .wait(han_decidido(R, K, T, N));
       if (renuncia(R, K, T, _)) {
           .print("Se vuelve a anunciar ", T, ": alguna unidad ha preferido otro foco");
           !anunciar(R, K + 1, foco(T, Req, X, Y, Dl, W), Otras);
       } else {
           .print("Coalición para ", T, ": ", C);
           !crear_coalicion(T, C);
           lookupArtifact(T, Tarea);
           asignar(C)[artifact_id(Tarea)];
           !!supervisar_coalicion(T);
       }.
+!concluir(_, _, _, _).

// Los mensajes de un iniciador a sí mismo no se envían ni se cuentan.
+!decir(self, Contenido) <- +Contenido.
+!decir(Yo, Contenido) : .my_name(Yo) <- +Contenido.
+!decir(I, Contenido) <- !enviar(I, tell, Contenido).

+!olvidar_negociacion(R)
    <- .abolish(cfp(R, _, _));
       .abolish(propuesta_enviada(R, _, _));
       .abolish(propuesta(R, _, _, _));
       .abolish(sin_propuesta(R, _, _, _));
       .abolish(seleccion(R, _, _, _));
       .abolish(aceptada(R, _, _, _));
       .abolish(rechazada(R, _, _));
       .abolish(desierto(R, _, _));
       .abolish(confirma(R, _, _, _));
       .abolish(renuncia(R, _, _, _)).
