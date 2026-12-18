unit gestionClientesUnit;
{$codepage UTF8}


interface
    uses crt, Dos, interfazDeUsuarioUnit, arbolClientesUnit, archivoClientesUnit, verificacionUnit, tiposUnit, clientesUnit; 
    procedure gestionDeClientes(var f : tArchivoClientes; var aClientes : tArbolClientes);

implementation

    const
        minA = 1800;
    
    var
        maxA : Word;

    procedure gestionDeClientes(var f : tArchivoClientes; var aClientes : tArbolClientes);
    var
        ventanaActual : infoVentana;
        menuActual : registroMenu;
        tempString : String;
        teclaPresionada : tecla;
        seleccionActual, indiceCliente : Integer;
        cliente : datosCliente;
        registrado, stop, hayErrorDni : Boolean;
        a,m,d,wD : Word;

        type
            tModoFormulario = (modoVer, modoEditar, modoAlta);

            tCompletados = array[1..5] of Boolean;

            registroFormulario = record
                modo          : tModoFormulario;
                ventana       : infoVentana; 
                seleccion     : 1..8;
                editandoTexto : Boolean;
                hayError      : Boolean;
                textoTemp     : String;
                campoFecha    : 0..3; 
                completados   : tCompletados;
            end;

        procedure campoValido(campo : Integer; cliente : datosCliente; var error : String; var validInput : Boolean);
        begin
            case campo of
                1: verificarNombre(cliente.apellidoYNombres, validInput, error);
                2: verificarDireccion(cliente.direccion, validInput, error);
                4: verificarCel(cliente.celular, validInput, error);
                5: verificarEmail(cliente.email, validInput, error);
            else
                validInput := false;
            end;
        end;

        function etiquetaCampo(campo : Integer) : String;
        begin
            case campo of
                1: etiquetaCampo := 'Apellidos y Nombres: ';
                2: etiquetaCampo := 'Direccion: ';
                3: etiquetaCampo := 'Fecha Nac: ';
                4: etiquetaCampo := 'Celular: ';
                5: etiquetaCampo := 'Email: ';
            else
                etiquetaCampo := '';
            end;
        end;

        function obtenerCampo(cliente : datosCliente; campo : Integer) : String;
        begin
            case campo of
                1: obtenerCampo := cliente.apellidoYNombres;
                2: obtenerCampo := cliente.direccion;
                4: obtenerCampo := cliente.celular;
                5: obtenerCampo := cliente.email;
            else
                obtenerCampo := '';
            end;
        end;

        procedure asignarCampo(var cliente : datosCliente; campo : Integer; valor : String);
        begin
            case campo of
                1: cliente.apellidoYNombres := valor;
                2: cliente.direccion := valor;
                4: cliente.celular := valor;
                5: cliente.email := valor;
            end;
        end;

        { Linea de mensaje en la parte inferior de la ventana (misma que usa gestionPolizasUnit). }
        procedure escribirMensajeInferior(ventana : infoVentana; msg : String; color : Byte);
        var
            v : infoVentana;
            anchoInterno : Integer;
        begin
            anchoInterno := Integer(ventana.bottomRight.x) - Integer(ventana.topLeft.x) - 3;
            if (anchoInterno >= 1) then
            begin
                v := ventana;
                v.cursor.x := ventana.topLeft.x + 2;
                v.cursor.y := ventana.bottomRight.y - 1;
                limpiarLineaEnVentana(v);
                if Length(msg) > 0 then
                    escribirSeguido(v, Copy(msg, 1, anchoInterno), color);
                TextColor(White);
            end;
        end;

        procedure limpiarError(var form : registroFormulario);
        begin
            escribirMensajeInferior(form.ventana, '', White);
            form.hayError := false;
        end;

        procedure mostrarError(var form : registroFormulario; const msg : String);
        begin
            escribirMensajeInferior(form.ventana, msg, LightRed);
            form.hayError := true;
            ReadKey;
        end;

        function moverSeleccion(sel, delta : Integer) : Integer;
        begin
            repeat
                sel := sel + delta;
                if (sel < 1) then sel := 8;
                if (sel = 7) and (delta = 1) then sel := 8;
                if (sel = 7) and (delta = -1) then sel := 6;
                if (sel > 8) then sel := 1;
            until sel <> 6;
            moverSeleccion := sel;
        end;

        function todosCompletados(form : registroFormulario) : Boolean;
        var
            i : Integer;
            ok : Boolean;
        begin
            ok := true;
            for i := 1 to 5 do
                if not form.completados[i] then
                    ok := false;
            todosCompletados := ok;
        end;

        procedure inicializarFormulario(var form : registroFormulario; modo : tModoFormulario);
        var
            i : Integer;
        begin
            form.modo := modo;
            if modo = modoVer then
                form.seleccion := 8
            else
                form.seleccion := 1;
            form.editandoTexto := false;
            form.hayError := false;
            form.textoTemp := '';
            form.campoFecha := 0;
            for i := 1 to 5 do
                form.completados[i] := false;
        end;

        procedure escribirValor(valor : String; mostrarFinal : Boolean; color : Byte; var ventana : infoVentana);
        var
            disponible : Integer;
            s : String;
        begin
            disponible := espacioLibre(ventana);
            s := valor;
            if disponible < 1 then
                s := ''
            else if Length(s) > disponible then
            begin
                if mostrarFinal then
                    s := Copy(s, Length(s) - disponible + 1, disponible)
                else if disponible > 2 then
                    s := Copy(s, 1, disponible - 2) + '..'
                else
                    s := Copy(s, 1, disponible);
            end;
            escribirSeguido(ventana, s, color);
        end;

        procedure escribirFecha(cliente : datosCliente; form : registroFormulario; colorBase : Byte; var ventana : infoVentana);
        var
            pendiente : Boolean;
            colorD, colorM, colorA : Byte;
        begin
            pendiente := (form.modo = modoAlta) and (not form.completados[3]) and (form.campoFecha = 0);

            if pendiente then
                colorBase := DarkGray;

            colorD := colorBase;
            colorM := colorBase;
            colorA := colorBase;
            if form.campoFecha = 1 then colorD := Yellow;
            if form.campoFecha = 2 then colorM := Yellow;
            if form.campoFecha = 3 then colorA := Yellow;

            escribirSeguido(ventana, numeroConCeros(cliente.fechaDeNacimiento.D, 2), colorD);
            escribirSeguido(ventana, '/', colorBase);
            escribirSeguido(ventana, numeroConCeros(cliente.fechaDeNacimiento.M, 2), colorM);
            escribirSeguido(ventana, '/', colorBase);
            escribirSeguido(ventana, numeroConCeros(cliente.fechaDeNacimiento.A, 4), colorA);
        end;

        procedure dibujarFila(cliente : datosCliente; form : registroFormulario; i : Integer);
        var
            v : infoVentana;
            filaActiva, editando : Boolean;
            colorBase : Byte;
        begin
            if form.ventana.topLeft.x <> 0 then
            begin
                v := form.ventana;
                v.cursor.y := v.cursor.y + i - 1;

                limpiarLineaEnVentana(v);

                editando := form.editandoTexto or (form.campoFecha <> 0);
                filaActiva := (i = form.seleccion);
                if filaActiva then colorBase := Cyan else colorBase := White;

                if filaActiva then
                begin
                    if editando and (i <= 5) then
                        escribirSeguido(v, '> [EDITANDO] ', colorBase)
                    else
                        escribirSeguido(v, '> ', colorBase);
                end
                else
                    escribirSeguido(v, '  ', colorBase);

                case i of
                    1, 2, 4, 5:
                    begin
                        escribirSeguido(v, etiquetaCampo(i), colorBase);
                        if filaActiva and form.editandoTexto then
                            escribirValor(form.textoTemp + '_', true, White, v)
                        else if (form.modo = modoAlta) and (not form.completados[i]) then
                            escribirSeguido(v, '<pendiente>', DarkGray)
                        else
                            escribirValor(obtenerCampo(cliente, i), false, colorBase, v);
                    end;

                    3:
                    begin
                        escribirSeguido(v, etiquetaCampo(3), colorBase);
                        escribirFecha(cliente, form, colorBase, v);
                    end;

                    6:
                    begin
                        escribirSeguido(v, 'Estado: ', colorBase);
                        if cliente.estado then
                            escribirSeguido(v, 'Activo', colorBase)
                        else
                            escribirSeguido(v, 'Inactivo', colorBase);
                    end;

                    7:
                    begin
                        escribirSeguido(v, 'Cantidad de Pólizas activas: ' + integerToString(cliente.cantPol),colorBase);  
                    end;

                    8:
                    begin
                        case form.modo of
                            modoVer:
                                escribirSeguido(v, '--- EDITAR ---', colorBase);
                            modoEditar:
                                if cliente.estado then
                                    escribirSeguido(v, '--- DAR DE BAJA ---', LightRed)
                                else
                                    escribirSeguido(v, '--- DAR DE ALTA ---', LightGreen);
                            modoAlta:
                                if todosCompletados(form) then
                                    escribirSeguido(v, '--- CONFIRMAR DATOS ---', LightGreen)
                                else
                                    escribirSeguido(v, '--- CONFIRMAR DATOS ---', DarkGray);
                        end;
                    end;
                end;

                TextColor(White);
                GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);
            end;
        end;

        procedure dibujarFormularioCompleto(cliente : datosCliente; var form : registroFormulario);
        var
            i : Integer;
            titulo : String;
        begin
            dibujarEscape(false);

            case form.modo of
                modoAlta: titulo := 'Nuevo Cliente con DNI: ' + cliente.DNI;
                modoVer: titulo := 'Datos de Cliente con DNI: ' + cliente.DNI;
                modoEditar: titulo := 'Modificacion de Cliente con DNI: ' + cliente.DNI;
            end;


            form.ventana := dibujarVentana(titulo, 62, 8, 0, 0);
            for i := 1 to 8 do
                dibujarFila(cliente, form, i)
        end;

        procedure moverFila(cliente : datosCliente; var form : registroFormulario; delta : Integer);
        var
            anterior : Integer;
        begin
            anterior := form.seleccion;
            form.seleccion := moverSeleccion(anterior, delta);
            dibujarFila(cliente, form, anterior);
            dibujarFila(cliente, form, form.seleccion);
        end;

        procedure editarCampoTexto(var cliente : datosCliente; var form : registroFormulario; var confirmado : Boolean);
        var
            k : tecla;
            copia : datosCliente;
            error : String;
            inputValido : Boolean;
            campo : Integer;
            max : Word;
        begin
            campo := form.seleccion;
            form.textoTemp := obtenerCampo(cliente, campo);
            form.editandoTexto := true;

            if (campo = 1) or (campo = 5) then
                max := 64
            else
                max := 32;

            confirmado := false;
            repeat
                dibujarFila(cliente, form, campo);
                k := texto;
                if form.hayError then
                    limpiarError(form);
                if campo = 4 then
                    leerSoloNumeros(form.textoTemp, max, k)
                else
                    leerSoloTexto(form.textoTemp, max, k);

                if k = enter then
                begin
                    copia := cliente;
                    asignarCampo(copia, campo, suprimirEspacios(form.textoTemp));
                    campoValido(campo, copia, error, inputValido);
                    if inputValido then
                    begin
                        cliente := copia;

                        if campo = 1 then
                            cliente.apellidoYNombres := aplicarMayus(cliente.apellidoYNombres)
                        else if campo = 2 then
                            cliente.direccion := aplicarMayus(cliente.direccion);

                        confirmado := true;
                    end
                    else
                        mostrarError(form, error);
                end;
            until confirmado or (k = escape);

            form.editandoTexto := false;
        end;

        procedure editarFecha(var cliente : datosCliente; var form : registroFormulario; var confirmado : Boolean);
        var
            k : tecla;
            copia : datosCliente;
            d, m, a : Integer;
        begin
            copia := cliente;
            d := copia.fechaDeNacimiento.D;
            m := copia.fechaDeNacimiento.M;
            a := copia.fechaDeNacimiento.A;

            form.campoFecha := 1;
            confirmado := false;

            repeat
                copia.fechaDeNacimiento.D := d;
                copia.fechaDeNacimiento.M := m;
                copia.fechaDeNacimiento.A := a;

                dibujarFila(copia, form, 3);
                k := leerTecla;

                case k of
                    izquierda:
                        if form.campoFecha > 1 then Dec(form.campoFecha);
                    derecha:
                        if form.campoFecha < 3 then Inc(form.campoFecha);
                    arriba:
                    begin
                        case form.campoFecha of
                            1: 
                            begin 
                                Inc(d); 
                                if d > diasDelMes(m, a) then d := 1; 
                            end;
                            2: 
                            begin 
                                Inc(m); 
                                if m > 12 then m := 1; 
                            end;
                            3: if a < maxA then Inc(a);
                        end;
                    end;
                    abajo:
                    begin
                        case form.campoFecha of
                            1: 
                            begin 
                                Dec(d); 
                                if d < 1 then d := diasDelMes(m, a); 
                            end;
                            2: 
                            begin 
                                Dec(m); 
                                if m < 1 then m := 12; 
                            end;
                            3: if a > minA then Dec(a);
                        end;
                    end;
                end;

                if d > diasDelMes(m, a) then
                    d := diasDelMes(m, a);

                if k = enter then
                begin
                    copia.fechaDeNacimiento.D := d;
                    copia.fechaDeNacimiento.M := m;
                    copia.fechaDeNacimiento.A := a;
                    confirmado := true;
                end;
            until confirmado or (k = escape);

            form.campoFecha := 0;
            if confirmado then
                cliente := copia;
        end;

        procedure guardarCliente(var f : tArchivoClientes; indiceRegistro : Integer; cliente : datosCliente);
        begin
            escribirArchivoClientes(f, indiceRegistro, cliente);
            modificarClienteEnArbolOrdDNI(aClientes, cliente);
        end;

        procedure menuModificacionCliente(var f : tArchivoClientes; indiceRegistro : Integer; var cliente : datosCliente);
        var
            form : registroFormulario;
            k : tecla;
            salir, confirmado : Boolean;
            menuConfirmacion : registroMenu;
            seleccionConfirmacion : Integer;
        begin
            inicializarFormulario(form, modoEditar);
            salir := false;
            ClrScr;
            dibujarFormularioCompleto(cliente, form);

            if cliente.estado = False then
                moverFila(cliente, form, 6);  

            repeat
                k := leerTecla;
                if form.hayError then
                    limpiarError(form);

                case k of
                    arriba: 
                        begin 
                            if cliente.estado = True then
                                moverFila(cliente, form, -1)
                        end;
                    abajo:  
                        begin 
                            if cliente.estado = True then
                                moverFila(cliente, form, 1)
                        end;
                    escape: salir := true;
                    enter:
                        case form.seleccion of
                            1, 2, 4, 5:
                            begin
                                editarCampoTexto(cliente, form, confirmado);
                                if confirmado then
                                    guardarCliente(f, indiceRegistro, cliente);
                                dibujarFila(cliente, form, form.seleccion);
                            end;
                            3:
                            begin
                                editarFecha(cliente, form, confirmado);
                                if confirmado then
                                    guardarCliente(f, indiceRegistro, cliente);
                                dibujarFila(cliente, form, 3);
                            end;

                            8: 
                            begin
                                inicializarMenu(menuConfirmacion);
                                agregarOpcion(menuConfirmacion, 'Si');
                                agregarOpcion(menuConfirmacion, 'No');
                                seleccionConfirmacion := 1;

                                if cliente.estado then
                                    menuHorizontal('Esta seguro que desea dar de baja?', menuConfirmacion, seleccionConfirmacion, 30, 1, 0, 11)
                                else
                                    menuHorizontal('Esta seguro que desea dar de alta?', menuConfirmacion, seleccionConfirmacion, 30, 1, 0, 11);

                                if seleccionConfirmacion = 1 then
                                begin
                                    cliente.estado := not cliente.estado;
                                    guardarCliente(f, indiceRegistro, cliente);
                                end;

                                ClrScr;
                                dibujarFormularioCompleto(cliente, form);
                            end;
                        end;
                end;
            until salir;

            ClrScr;
        end;

        procedure menuVisualizacionCliente(var f : tArchivoClientes; indiceRegistro : Integer; var cliente : datosCliente);
        var
            form : registroFormulario;
            k : tecla;
            salir : Boolean;
        begin
            inicializarFormulario(form, modoVer);
            salir := false;
            ClrScr;
            dibujarFormularioCompleto(cliente, form);

            repeat
                k := leerTecla;

                case k of
                    escape: salir := true;
                    enter:
                    begin
                        menuModificacionCliente(f, indiceRegistro, cliente);
                        ClrScr;
                        dibujarFormularioCompleto(cliente, form);
                    end;
                end;
            until salir;

            ClrScr;
        end;

        procedure menuAltaCliente(var f : tArchivoClientes; dni : tDNI; var registrado : Boolean);
        var
            cliente : datosCliente;
            form : registroFormulario;
            k : tecla;
            salir, confirmado : Boolean;
        begin
            registrado := false;
            inicializarCliente(cliente, dni);
            inicializarFormulario(form, modoAlta);
            salir := false;
            ClrScr;
            dibujarFormularioCompleto(cliente, form);

            repeat
                k := leerTecla;
                if form.hayError then
                    limpiarError(form);

                case k of
                    arriba: moverFila(cliente, form, -1);
                    abajo:  moverFila(cliente, form, 1);
                    escape: salir := true;
                    enter:
                        case form.seleccion of
                            1, 2, 4, 5:
                            begin
                                editarCampoTexto(cliente, form, confirmado);
                                if confirmado then
                                    form.completados[form.seleccion] := true;
                                dibujarFila(cliente, form, form.seleccion);
                                dibujarFila(cliente, form, 8);
                            end;
                            3:
                            begin
                                editarFecha(cliente, form, confirmado);
                                if confirmado then
                                    form.completados[3] := true;
                                dibujarFila(cliente, form, 3);
                                dibujarFila(cliente, form, 8);
                            end;
                            8:
                                if todosCompletados(form) then
                                begin
                                    agregarCliente(f, cliente);
                                    cargarArbolClientesOrdDNI(aClientes, f);
                                    registrado := true;
                                    salir := true;
                                end;
                        end;
                end;
            until salir;

            ClrScr;
        end;

    begin
        GetDate(a,m,d,wD);
        maxA := a - 18;
        ClrScr;
        tempString := '';
        stop := false;
        dibujarEscape(false);
        ventanaActual := dibujarVentana('Gestion de clientes', 40, 1, 0, 0);
        hayErrorDni := false;
        repeat
            escribirEnVentana(ventanaActual, 'DNI: ' + tempString + ' ');
            GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);

            teclaPresionada := numero;
            leerSoloNumeros(tempString, 8, teclaPresionada);

            if hayErrorDni then
            begin
                escribirMensajeInferior(ventanaActual, '', White);
                hayErrorDni := false;
            end;

            if teclaPresionada = escape then
                stop := true;

            if teclaPresionada = enter then
            begin
                if esDNI(tempString) then
                    stop := true
                else
                begin
                    escribirMensajeInferior(ventanaActual, 'DNI invalido: ingrese 7 u 8 digitos', LightRed);
                    hayErrorDni := true;
                end;
            end;
        until stop;

        if teclaPresionada <> escape then
        begin
            tempString := completarCeros(tempString);

            asegurarArbolClientesOrdDNI(aClientes, f);
            indiceCliente := buscarPosicionClientePorDNI(aClientes, tempString);

            if indiceCliente = -1 then
            begin
                ClrScr;
                inicializarMenu(menuActual);
                agregarOpcion(menuActual, 'Registrar');
                agregarOpcion(menuActual, 'Salir');
                seleccionActual := 1;
                menuHorizontal('El DNI ' + tempString  + ' no esta registrado', menuActual, seleccionActual, 30, 1, 0, 0);

                if seleccionActual = 1 then
                    menuAltaCliente(f, tempString, registrado);
            end
            else
            begin
                cliente := buscarDatosCliente(f, indiceCliente);
                menuVisualizacionCliente(f, indiceCliente, cliente);
            end;
        end;
    end;

end.