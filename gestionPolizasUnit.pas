unit gestionPolizasUnit;
{$codepage UTF8}

interface
    uses crt, Dos, interfazDeUsuarioUnit, arbolClientesUnit, arbolPolizasUnit, archivoClientesUnit, archivoPolizasUnit, clientesUnit, polizasUnit, tiposUnit, verificacionUnit;

    procedure gestionDePolizas(var fClientes : tArchivoClientes; var fPolizas : tArchivoPolizas; var aClientes : tArbolClientes; var aPolizas : tArbolPolizas);


implementation

    var
        aActual : Word;

    procedure gestionDePolizas(var fClientes : tArchivoClientes; var fPolizas : tArchivoPolizas; var aClientes : tArbolClientes; var aPolizas : tArbolPolizas);
    var
        menuActual : registroMenu;
        auxWindInfo : infoVentana;
        dniStr, patenteStr : String;
        seleccionActual, indicePoliza, indiceCliente : Integer;
        cliente : datosCliente;
        poliza : datosPoliza;
        stop, polizaRegistrada : Boolean;
        a,m,d,wD : Word;

        type
            tModoFormularioPoliza = (modoVerPoliza, modoEditarPoliza, modoAltaPoliza);
            tCompletadosPoliza = array[1..6] of Boolean;

            registroFormularioPoliza = record
                modo            : tModoFormularioPoliza;
                ventana         : infoVentana; 
                seleccion       : 1..10;
                editandoTexto   : Boolean;
                hayError        : Boolean;
                textoTemp       : String;
                campoFecha      : 0..3; 
                completados     : tCompletadosPoliza;
                tipoFechaActiva : 5..6;
            end;

            registroFormularioBusquedaPoliza = record
                ventana       : infoVentana;
                seleccion     : 1..3;
                editandoTexto : Boolean;
                hayError        : Boolean;
                textoTemp     : String;
                completados   : array[1..2] of Boolean;
            end;
        
        function etiquetaCampoPoliza(campo : Integer) : String;
        begin
            case campo of
                1: etiquetaCampoPoliza := 'Marca: ';
                2: etiquetaCampoPoliza := 'Modelo: ';
                3: etiquetaCampoPoliza := 'Año Vehiculo: ';
                4: etiquetaCampoPoliza := 'Cobertura: ';
                5: etiquetaCampoPoliza := 'Vigencia Desde: ';
                6: etiquetaCampoPoliza := 'Vigencia Hasta: ';
            else
                etiquetaCampoPoliza := '';
            end;
        end;

        procedure recalcularMontosPoliza(var poliza : datosPoliza);
        begin
            poliza.sumaAsegurada := valorAseguradoPoliza(poliza);
            poliza.valorCuota := valorCuotaPoliza(poliza);
        end;

        procedure limpiarError(var formulario : registroFormularioPoliza);
        var
            vMsg : infoVentana;
            i, anchoInterno : Integer;
            limpio : String;
        begin
            anchoInterno := Integer(formulario.ventana.bottomRight.x) - Integer(formulario.ventana.topLeft.x) - 3;
            if anchoInterno >= 1 then
            begin
                limpio := '';
                for i := 1 to anchoInterno do
                    limpio := limpio + ' ';

                vMsg := formulario.ventana;
                vMsg.cursor.x := formulario.ventana.topLeft.x + 2;
                vMsg.cursor.y := formulario.ventana.bottomRight.y - 1;
                escribirSeguido(vMsg, limpio, White);
                TextColor(White);
                formulario.hayError := false;  
            end;
        end;

        procedure limpiarErrorBusqueda(var formulario : registroFormularioBusquedaPoliza);
        var
            vMsg : infoVentana;
            i, anchoInterno : Integer;
            limpio : String;
        begin
            anchoInterno := Integer(formulario.ventana.bottomRight.x) - Integer(formulario.ventana.topLeft.x) - 3;
            if (anchoInterno >= 1) then
            begin
                limpio := '';
                for i := 1 to anchoInterno do
                    limpio := limpio + ' ';

                vMsg := formulario.ventana;
                vMsg.cursor.x := formulario.ventana.topLeft.x + 2;
                vMsg.cursor.y := formulario.ventana.bottomRight.y - 1;
                escribirSeguido(vMsg, limpio, White);
                TextColor(White);
                formulario.hayError := false;
            end;
        end;

        procedure mostrarError(var formulario : registroFormularioPoliza; const msg : String);
        var
            vMsg : infoVentana;
            anchoInterno : Integer;
        begin
            limpiarError(formulario);

            if Length(msg) > 0 then
            begin
                anchoInterno := Integer(formulario.ventana.bottomRight.x) - Integer(formulario.ventana.topLeft.x) - 3;
                vMsg := formulario.ventana;
                vMsg.cursor.x := formulario.ventana.topLeft.x + 2;
                vMsg.cursor.y := formulario.ventana.bottomRight.y - 1;
                escribirSeguido(vMsg, Copy(msg, 1, anchoInterno), LightRed);
                TextColor(White);
                formulario.hayError := true;
            end;

            ReadKey;
        end;

        procedure mostrarErrorBusqueda(var formulario : registroFormularioBusquedaPoliza; const msg : String);
        var
            vMsg : infoVentana;
            anchoInterno : Integer;
        begin
            limpiarErrorBusqueda(formulario);

            if Length(msg) > 0 then
            begin
                anchoInterno := Integer(formulario.ventana.bottomRight.x) - Integer(formulario.ventana.topLeft.x) - 3;
                vMsg := formulario.ventana;
                vMsg.cursor.x := formulario.ventana.topLeft.x + 2;
                vMsg.cursor.y := formulario.ventana.bottomRight.y - 1;
                escribirSeguido(vMsg, Copy(msg, 1, anchoInterno), LightRed);
                TextColor(White);
                formulario.hayError := true;
            end;

            ReadKey;
        end;

        function obtenerCampoPolizaTexto(poliza : datosPoliza; campo : Integer) : String;
        begin
            case campo of
                1: obtenerCampoPolizaTexto := poliza.marca;
                2: obtenerCampoPolizaTexto := poliza.modelo;
                3: obtenerCampoPolizaTexto := integerToString(poliza.yearVehicle);
            else
                obtenerCampoPolizaTexto := '';
            end;
        end;

        function todosCompletadosPoliza(form : registroFormularioPoliza) : Boolean;
        var
            i : Integer;
            ok : Boolean;
        begin
            ok := true;
            for i := 1 to 6 do
                if not form.completados[i] then
                    ok := false;
            todosCompletadosPoliza := ok;
        end;

        procedure escribirFechaPoliza(fecha : tFecha; form : registroFormularioPoliza; campoActual, filaEval : Integer; colorBase : Byte; var ventana : infoVentana);
        var
            pendiente : Boolean;
            colorD, colorM, colorA : Byte;
        begin
            pendiente := (form.modo = modoAltaPoliza) and (not form.completados[filaEval]) and (form.campoFecha = 0);

            if pendiente then
                colorBase := DarkGray;

            colorD := colorBase;
            colorM := colorBase;
            colorA := colorBase;
            if (form.campoFecha > 0) and (form.tipoFechaActiva = filaEval) then
            begin
                if form.campoFecha = 1 then colorD := Yellow;
                if form.campoFecha = 2 then colorM := Yellow;
                if form.campoFecha = 3 then colorA := Yellow;
            end;

            escribirSeguido(ventana, numeroConCeros(fecha.D, 2), colorD);
            escribirSeguido(ventana, '/', colorBase);
            escribirSeguido(ventana, numeroConCeros(fecha.M, 2), colorM);
            escribirSeguido(ventana, '/', colorBase);
            escribirSeguido(ventana, numeroConCeros(fecha.A, 4), colorA);
        end;

        procedure dibujarFilaPoliza(poliza : datosPoliza; form : registroFormularioPoliza; i : Integer);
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
                    if editando and (i <= 6) then
                        escribirSeguido(v, '> [EDITANDO] ', colorBase)
                    else
                        escribirSeguido(v, '> ', colorBase);
                end
                else
                    escribirSeguido(v, '  ', colorBase);

                case i of
                    1..2:
                    begin
                        escribirSeguido(v, etiquetaCampoPoliza(i), colorBase);
                        if (filaActiva) and (form.editandoTexto) then
                            escribirSeguido(v, form.textoTemp + '_', White)
                        else if (form.modo = modoAltaPoliza) and (not form.completados[i]) then
                            escribirSeguido(v, '<pendiente>', DarkGray)
                        else
                            escribirSeguido(v, obtenerCampoPolizaTexto(poliza, i), colorBase);
                    end;
                    3:
                    begin
                        escribirSeguido(v, etiquetaCampoPoliza(3), colorBase);
                        if filaActiva and form.editandoTexto then
                            escribirSeguido(v, integerToString(poliza.yearVehicle), Yellow)
                        else if (form.modo <> modoVerPoliza) and (not form.completados[3]) then
                            escribirSeguido(v, '<pendiente>', DarkGray)
                        else
                            escribirSeguido(v, integerToString(poliza.yearVehicle), colorBase);
                    end;
                    4:
                    begin
                        escribirSeguido(v, etiquetaCampoPoliza(4), colorBase);
                        if filaActiva and form.editandoTexto then
                            escribirSeguido(v, obtenerTextoCobertura(poliza.cobertura), Yellow)
                        else if (form.modo <> modoVerPoliza) and (not form.completados[4]) then
                            escribirSeguido(v, '<pendiente>', DarkGray)
                        else
                            escribirSeguido(v, obtenerTextoCobertura(poliza.cobertura), colorBase);
                    end;
                    5:
                    begin
                        escribirSeguido(v, etiquetaCampoPoliza(5), colorBase);
                        escribirFechaPoliza(poliza.fecha.vigenciaDesde, form, form.campoFecha, 5, colorBase, v);
                    end;
                    6:
                    begin
                        escribirSeguido(v, etiquetaCampoPoliza(6), colorBase);
                        escribirFechaPoliza(poliza.fecha.vigenciaHasta, form, form.campoFecha, 6, colorBase, v);
                    end;
                    7:
                    begin
                        escribirSeguido(v, 'Suma Asegurada: $', colorBase);
                        escribirSeguido(v, realToString(poliza.sumaAsegurada), colorBase);
                    end;
                    8:
                    begin
                        escribirSeguido(v, 'Valor Cuota: $', colorBase);
                        escribirSeguido(v, realToString(poliza.valorCuota), colorBase);
                    end;
                    9:
                    begin
                        escribirSeguido(v, 'Estado: ', colorBase);
                        if poliza.estado then
                            escribirSeguido(v, 'Activo', colorBase)
                        else
                            escribirSeguido(v, 'Inactivo', colorBase);
                    end;
                    10:
                    begin
                        case form.modo of
                            modoVerPoliza:
                                escribirSeguido(v, '--- OPCIONES ---', colorBase);
                            modoEditarPoliza:
                                if todosCompletadosPoliza(form) then
                                    escribirSeguido(v, '--- GUARDAR CAMBIOS ---', LightGreen)
                                else
                                    escribirSeguido(v, '--- GUARDAR CAMBIOS ---', DarkGray);
                            modoAltaPoliza:
                                if todosCompletadosPoliza(form) then
                                    escribirSeguido(v, '--- CONFIRMAR POLIZA ---', LightGreen)
                                else
                                    escribirSeguido(v, '--- CONFIRMAR POLIZA ---', DarkGray);
                        end;
                    end;
                end;

                TextColor(White);
                GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);
            end;
        end;

        procedure campoPolizaValido(campo : Integer; poliza : datosPoliza; var validInput : Boolean; var error : String);
        begin
            validInput := true;
            error := '';
            case campo of
                1: verificarMarca(poliza.marca, validInput, error);
                2: verificarModelo(poliza.modelo, poliza.marca, validInput, error);
                3: verificarYearVehicle(poliza.yearVehicle, LowerCase(poliza.modelo), validInput, error);
                4: validInput := true;
            else
                validInput := true;
            end;
        end;

        procedure editarCoberturaPoliza(var cobertura : tipoCobertura; var form : registroFormularioPoliza; tipoFila : Integer; var confirmado : Boolean; var polizaRef : datosPoliza);
        var
            k : tecla;
        begin
            form.editandoTexto := true;
            confirmado := false;

            repeat
                dibujarFilaPoliza(polizaRef, form, tipoFila);
                k := leerTecla;

                case k of
                    arriba:
                        if Ord(cobertura) > 0 then
                            cobertura := tipoCobertura(Ord(cobertura) - 1)
                        else
                            cobertura := tipoCobertura(4);
                    abajo:
                        if Ord(cobertura) < 4 then 
                            cobertura := tipoCobertura(Ord(cobertura) + 1)
                        else
                            cobertura := tipoCobertura(0);
                end;
            until (k = enter) or (k = escape);

            form.editandoTexto := false;
            if k = enter then
                confirmado := true;
        end;

        procedure editarYearVehiclePoliza(var yearV : Word; var form : registroFormularioPoliza; tipoFila : Integer; var confirmado : Boolean; var polizaRef : datosPoliza);
        var
            k : tecla;
            yearOriginal : Word;
            esValido : Boolean;
            errorMsg : String;
        begin
            yearOriginal := yearV;
            form.editandoTexto := true;
            confirmado := false;

            repeat
                dibujarFilaPoliza(polizaRef, form, tipoFila);
                k := leerTecla;
                if form.hayError then
                    limpiarError(form);

                case k of
                    arriba:
                        if yearV < 2026 then
                            Inc(yearV)
                        else
                            yearV := 1961;
                    abajo:
                        if yearV > 1961 then
                            Dec(yearV)
                        else
                            yearV := 2026;
                    enter:
                    begin
                        verificarYearVehicle(yearV, LowerCase(polizaRef.modelo), esValido, errorMsg);
                        if esValido then
                            confirmado := true
                        else
                        begin
                            mostrarError(form, errorMsg);
                        end;
                    end;
                end;
            until (k = enter) or (k = escape);

            form.editandoTexto := false;
            if not confirmado then
                yearV := yearOriginal;
        end;

        procedure dibujarFilaBusquedaPoliza(dni, patente : String; form : registroFormularioBusquedaPoliza; i : Integer);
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

                editando := form.editandoTexto;
                filaActiva := (i = form.seleccion);
                if filaActiva then colorBase := Cyan else colorBase := White;

                if filaActiva then
                begin
                    if editando and (i <= 2) then
                        escribirSeguido(v, '> [EDITANDO] ', colorBase)
                    else
                        escribirSeguido(v, '> ', colorBase);
                end
                else
                    escribirSeguido(v, '  ', colorBase);

                case i of
                    1:
                    begin
                        escribirSeguido(v, 'DNI: ', colorBase);
                        if filaActiva and form.editandoTexto then
                            escribirSeguido(v, form.textoTemp + '_', White)
                        else if dni = '' then
                            escribirSeguido(v, '<pendiente>', DarkGray)
                        else
                            escribirSeguido(v, dni, colorBase);
                    end;
                    2:
                    begin
                        escribirSeguido(v, 'Patente: ', colorBase);
                        if filaActiva and form.editandoTexto then
                            escribirSeguido(v, form.textoTemp + '_', White)
                        else if patente = '' then
                            escribirSeguido(v, '<pendiente>', DarkGray)
                        else
                            escribirSeguido(v, patente, colorBase);
                    end;
                    3:
                    begin
                        if form.completados[1] and form.completados[2] then
                            escribirSeguido(v, '--- BUSCAR / CONTINUAR ---', LightGreen)
                        else
                            escribirSeguido(v, '--- BUSCAR / CONTINUAR ---', DarkGray);
                    end;
                end;

                TextColor(White);
                GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);
            end;
        end;

        procedure ingresarDniPatenteFormulario(var dni : tDNI; var patente : tPatente; var cancel : Boolean; var arbolPolizas : tArbolPolizas; var archivoPolizas : tArchivoPolizas);
        var
            form : registroFormularioBusquedaPoliza;
            k : tecla;
            salir, confirmado, existePatente : Boolean;
            i : Integer;
            polizaExistente : datosPoliza;
        begin
            form.seleccion := 1;
            form.editandoTexto := false;
            form.textoTemp := '';
            dni := '';
            patente := '';
            form.completados[1] := false;
            form.completados[2] := false;
            cancel := false;
            salir := false;

            ClrScr;
            dibujarEscape(false);
            form.ventana := dibujarVentana('Gestion de Polizas - Ingreso', 55, 3, 0, 0);

            for i := 1 to 3 do
                dibujarFilaBusquedaPoliza(dni, patente, form, i);

            repeat
                k := leerTecla;
                if form.hayError then
                    limpiarErrorBusqueda(form);
                case k of
                    arriba:
                    begin
                        if form.seleccion > 1 then Dec(form.seleccion);
                        dibujarFilaBusquedaPoliza(dni, patente, form, form.seleccion + 1);
                        dibujarFilaBusquedaPoliza(dni, patente, form, form.seleccion);
                    end;
                    abajo:
                    begin
                        if form.seleccion < 3 then Inc(form.seleccion);
                        dibujarFilaBusquedaPoliza(dni, patente, form, form.seleccion - 1);
                        dibujarFilaBusquedaPoliza(dni, patente, form, form.seleccion);
                    end;
                    escape:
                    begin
                        cancel := true;
                        salir := true;
                    end;
                    enter:
                    begin
                        case form.seleccion of
                            1, 2:
                            begin
                                if form.seleccion = 1 then form.textoTemp := dni else form.textoTemp := patente;
                                form.editandoTexto := true;
                                confirmado := false;

                                repeat
                                    dibujarFilaBusquedaPoliza(dni, patente, form, form.seleccion);
                                    k := texto;
                                    if form.hayError then
                                        limpiarErrorBusqueda(form);
                                    if form.seleccion = 1 then
                                        leerSoloNumeros(form.textoTemp, 8, k)
                                    else
                                        leerSoloTexto(form.textoTemp, 7, k);

                                    if k = enter then
                                    begin
                                        if form.seleccion = 1 then
                                        begin
                                            if esDNI(form.textoTemp) then
                                            begin
                                                dni := completarCeros(form.textoTemp);
                                                form.completados[1] := true;
                                                confirmado := true;
                                            end
                                            else
                                            begin
                                                form.completados[1] := false;
                                                mostrarErrorBusqueda(form, 'DNI invalido: ingrese 7 u 8 digitos.');
                                            end;
                                        end
                                        else
                                        begin
                                            form.textoTemp := UpCase(suprimirEspacios(form.textoTemp));
                                            if not esPatente(form.textoTemp) then
                                            begin
                                                form.completados[2] := false;
                                                mostrarErrorBusqueda(form, 'Formato de patente invalido.');
                                            end
                                            else
                                            begin
                                                cargarAArbolPolizasOrdPatente(arbolPolizas, archivoPolizas);
                                                obtenerPolizaArbolPolizasOrdPatente(arbolPolizas, form.textoTemp, polizaExistente, existePatente);
                                                if existePatente then
                                                begin
                                                    if polizaExistente.DNI = completarCeros(dni) then
                                                    begin
                                                        patente := form.textoTemp;
                                                        form.completados[2] := true;
                                                        confirmado := true;
                                                    end
                                                    else
                                                    begin
                                                        form.completados[2] := false;
                                                        mostrarErrorBusqueda(form, 'La patente ya existe con otro DNI (' + polizaExistente.DNI + ').');
                                                    end;
                                                end
                                                else
                                                begin
                                                    patente := form.textoTemp;
                                                    form.completados[2] := true;
                                                    confirmado := true;
                                                end;
                                            end;
                                        end;
                                    end;
                                until confirmado or (k = escape);
                                form.editandoTexto := false;
                                dibujarFilaBusquedaPoliza(dni, patente, form, form.seleccion);
                                dibujarFilaBusquedaPoliza(dni, patente, form, 3);
                            end;
                            3:
                            begin
                                if form.completados[1] and form.completados[2] then
                                    salir := true;
                            end;
                        end;
                    end;
                end;
            until salir;
            ClrScr;
        end;

        procedure asignarCampoPolizaTexto(var poliza : datosPoliza; campo : Integer; valor : String);
        var
            covInt : Integer;
        begin
            case campo of
                1: poliza.marca := suprimirEspacios(valor);
                2: poliza.modelo := suprimirEspacios(valor);
                3: poliza.yearVehicle := stringToInteger(valor);
                4: 
                begin
                    covInt := stringToInteger(valor);
                    if (covInt >= 1) and (covInt <= 5) then
                        poliza.cobertura := tipoCobertura(covInt - 1);
                end;
            end;
        end;

        function moverSeleccionPoliza(sel, delta : Integer) : Integer;
        begin
            repeat
                sel := sel + delta;
                if sel < 1 then sel := 10;
                if sel > 10 then sel := 1;
            until not (sel in [7, 8, 9]); { Salta Suma Asegurada, Valor Cuota y Estado }
            moverSeleccionPoliza := sel;
        end;

        procedure inicializarFormularioPoliza(var form : registroFormularioPoliza; modo : tModoFormularioPoliza);
        var
            i : Integer;
        begin
            form.modo := modo;
            if modo = modoVerPoliza then
                form.seleccion := 10
            else
                form.seleccion := 1;
            form.editandoTexto := false;
            form.textoTemp := '';
            form.campoFecha := 0;
            for i := 1 to 6 do
                form.completados[i] := false;
        end;

        procedure dibujarFormularioPolizaCompleto(poliza : datosPoliza; var form : registroFormularioPoliza);
        var
            i : Integer;
            titulo : String;
        begin
            dibujarEscape(false);
            case form.modo of
                modoAltaPoliza: titulo := 'Alta de Poliza - DNI: ' + poliza.DNI;
                modoVerPoliza: titulo := 'Datos de Poliza Nro: ' + poliza.numPol;
                modoEditarPoliza: titulo := 'Modificacion de Poliza Nro: ' + poliza.numPol;
            end;

            form.ventana := dibujarVentana(titulo, 66, 10, 0, 0);
            for i := 1 to 10 do
                dibujarFilaPoliza(poliza, form, i);
        end;

        procedure moverFilaPoliza(poliza : datosPoliza; var form : registroFormularioPoliza; delta : Integer);
        var
            anterior : Integer;
        begin
            anterior := form.seleccion;
            form.seleccion := moverSeleccionPoliza(anterior, delta);
            dibujarFilaPoliza(poliza, form, anterior);
            dibujarFilaPoliza(poliza, form, form.seleccion);
        end;

        procedure editarCampoTextoPoliza(var poliza : datosPoliza; var form : registroFormularioPoliza; var confirmado : Boolean);
        var
            k : tecla;
            copia : datosPoliza;
            errorMsg : String;
            inputValido : Boolean;
            campo : Integer;
            max : Word;
        begin
            campo := form.seleccion;
            form.textoTemp := obtenerCampoPolizaTexto(poliza, campo);
            form.editandoTexto := true;

            if campo = 1 then max := 20
            else if campo = 2 then max := 40
            else max := 4;

            confirmado := false;
            repeat
                dibujarFilaPoliza(poliza, form, campo);
                k := texto;
                if form.hayError then
                    limpiarError(form);
                if campo = 3 then
                    leerSoloNumeros(form.textoTemp, max, k)
                else
                    leerSoloTexto(form.textoTemp, max, k);

                if k = enter then
                begin
                    copia := poliza;
                    asignarCampoPolizaTexto(copia, campo, form.textoTemp);
                    campoPolizaValido(campo, copia, inputValido, errorMsg);
                    if inputValido then
                    begin
                        poliza := copia;

                        if campo = 1 then
                            poliza.marca := aplicarMayus(poliza.marca)
                        else if campo = 2 then
                            poliza.modelo := aplicarMayus(poliza.modelo);

                        confirmado := true;
                    end
                    else
                    begin
                        mostrarError(form, errorMsg);
                    end;
                end;
            until confirmado or (k = escape);

            form.editandoTexto := false;
        end;

        procedure editarFechaPoliza(var fecha : tFecha; var form : registroFormularioPoliza; tipoFila : Integer; var confirmado : Boolean; var polizaRef : datosPoliza);
        var
            k : tecla;
            d, m, a, d2, m2, a2 : Integer;
            errorMsg : String;
            esValido : Boolean;
        begin
            d := fecha.D;
            m := fecha.M;
            a := fecha.A;

            d2 := fecha.D;
            m2 := fecha.M;
            a2 := fecha.A;

            form.campoFecha := 1;
            form.tipoFechaActiva := tipoFila;
            confirmado := false;

            repeat
                fecha.D := d;
                fecha.M := m;
                fecha.A := a;

                dibujarFilaPoliza(polizaRef, form, tipoFila);
                k := leerTecla;

                if form.hayError then
                    limpiarError(form);

                case k of
                    izquierda:
                        if form.campoFecha > 1 then Dec(form.campoFecha);
                    derecha:
                        if form.campoFecha < 3 then Inc(form.campoFecha);
                    arriba:
                    begin
                        case form.campoFecha of
                            1: begin Inc(d); if d > diasDelMes(m, a) then d := 1; end;
                            2: begin Inc(m); if m > 12 then m := 1; end;
                            3: if (a < (aActual + 100)) then Inc(a);
                        end;
                    end;
                    abajo:
                    begin
                        case form.campoFecha of
                            1: begin Dec(d); if d < 1 then d := diasDelMes(m, a); end;
                            2: begin Dec(m); if m < 1 then m := 12; end;
                            3: if a > (aActual - 100) then Dec(a);
                        end;
                    end;
                end;

                if d > diasDelMes(m, a) then
                    d := diasDelMes(m, a);

                if k = enter then
                begin
                    esValido := true;
                    errorMsg := '';

                    if tipoFila = 5 then
                    begin
                        if a > aActual then
                        begin
                            esValido := false;
                            errorMsg := 'Año de vigencia desde no puede ser mayor a ' + integerToString(aActual);
                        end;

                        if (a > polizaRef.fecha.vigenciaHasta.A) or 
                        ((a = polizaRef.fecha.vigenciaHasta.A) and (m > polizaRef.fecha.vigenciaHasta.M)) or
                        ((a = polizaRef.fecha.vigenciaHasta.A) and (m = polizaRef.fecha.vigenciaHasta.M) and (d >= polizaRef.fecha.vigenciaHasta.D)) then
                        begin
                            esValido := false;
                            errorMsg := 'La fecha desde debe ser menor a la fecha hasta';
                        end;
                    end
                    else if tipoFila = 6 then
                    begin
                        if (a < polizaRef.fecha.vigenciaDesde.A) or 
                        ((a = polizaRef.fecha.vigenciaDesde.A) and (m < polizaRef.fecha.vigenciaDesde.M)) or
                        ((a = polizaRef.fecha.vigenciaDesde.A) and (m = polizaRef.fecha.vigenciaDesde.M) and (d <= polizaRef.fecha.vigenciaDesde.D)) then
                        begin
                            esValido := false;
                            errorMsg := 'La fecha hasta debe ser mayor a la fecha desde';
                        end;
                    end;

                    if not esValido then
                    begin
                        mostrarError(form, errorMsg);
                        confirmado := false;
                    end
                    else
                    begin
                        fecha.D := d;
                        fecha.M := m;
                        fecha.A := a;
                        confirmado := true;
                    end;
                end;
            until confirmado or (k = escape);

            if k = escape then
            begin
                fecha.D := d2;
                fecha.M := m2;
                fecha.A := a2;      
            end;

            form.campoFecha := 0;
        end;

        procedure registrarPoliza(var fPol : tArchivoPolizas; poliza : datosPoliza);
        begin
            agregarPoliza(fPol, poliza);
            agregarAArbolPolizas(aPolizas, poliza, ultimaLineaArchivoPolizas(fPol));
        end;

        procedure guardarPoliza(var fPol : tArchivoPolizas; indiceRegistro : Integer; poliza : datosPoliza);
        begin
            escribirArchivoPolizas(fPol, indiceRegistro, poliza);
            modificarPolizaEnArbol(aPolizas, poliza);
        end;

        procedure menuFormularioPoliza(var ArchivoDeClientes : tArchivoClientes; var arbolDeClientes : tArbolClientes; var fPol : tArchivoPolizas; var dummyInfo : infoVentana; modo : tModoFormularioPoliza; indiceRegistro : Integer; dni : tDNI; patente : tPatente; var poliza : datosPoliza; var registrado : Boolean);
        var
            form : registroFormularioPoliza;
            polizaCopia : datosPoliza;
            k : tecla;
            salir, confirmado, esValido : Boolean;
            errorMsg : String;
            i,searchedPos : Integer;
            clienteTemp : datosCliente;
        begin
            registrado := false;
    
            if (modo = modoEditarPoliza) and (not poliza.estado) then
            begin
                form.ventana := dummyInfo;
                errorMsg := 'No se puede editar poliza inactiva'; //
                mostrarError(form, errorMsg);
            end
            else
            begin
                inicializarFormularioPoliza(form, modo);

                if modo = modoAltaPoliza then
                begin
                    inicializarPoliza(polizaCopia);
                    polizaCopia.numPol := generarNumeroDePoliza(fPol, FileSize(fPol));
                    polizaCopia.DNI := dni;
                    polizaCopia.patente := patente;
                end
                else
                begin
                    polizaCopia := poliza;
                    for i := 1 to 6 do
                        form.completados[i] := true;
                end;

                salir := false;
                ClrScr;
                recalcularMontosPoliza(polizaCopia);
                dibujarFormularioPolizaCompleto(polizaCopia, form);

                repeat
                    k := leerTecla;
                    if form.hayError then
                        limpiarError(form);

                    case k of
                        arriba: moverFilaPoliza(polizaCopia, form, -1);
                        abajo:  moverFilaPoliza(polizaCopia, form, 1);
                        escape: salir := true;
                        enter:
                            case form.seleccion of
                                1, 2:
                                begin
                                    editarCampoTextoPoliza(polizaCopia, form, confirmado);
                                    if confirmado then
                                    begin
                                        form.completados[form.seleccion] := true;

                                        if form.seleccion = 1 then
                                        begin
                                            verificarModelo(polizaCopia.modelo, polizaCopia.marca, esValido, errorMsg);
                                            if not esValido then
                                            begin
                                                polizaCopia.modelo := '';
                                                form.completados[2] := false;
                                                form.completados[3] := false;
                                            end;
                                        end;

                                        if form.completados[3] then
                                        begin
                                            verificarYearVehicle(polizaCopia.yearVehicle, LowerCase(polizaCopia.modelo), esValido, errorMsg);
                                            if not esValido then
                                                form.completados[3] := false;
                                        end;

                                        recalcularMontosPoliza(polizaCopia);
                                    end;
                                    dibujarFilaPoliza(polizaCopia, form, 1);
                                    dibujarFilaPoliza(polizaCopia, form, 2);
                                    dibujarFilaPoliza(polizaCopia, form, 3);
                                    dibujarFilaPoliza(polizaCopia, form, 7);
                                    dibujarFilaPoliza(polizaCopia, form, 8);
                                    dibujarFilaPoliza(polizaCopia, form, 10);
                                end;
                                3:
                                begin
                                    editarYearVehiclePoliza(polizaCopia.yearVehicle, form, 3, confirmado, polizaCopia);
                                    if confirmado then
                                    begin
                                        form.completados[3] := true;
                                        recalcularMontosPoliza(polizaCopia);
                                    end;
                                    dibujarFilaPoliza(polizaCopia, form, 3);
                                    dibujarFilaPoliza(polizaCopia, form, 7);
                                    dibujarFilaPoliza(polizaCopia, form, 8);
                                    dibujarFilaPoliza(polizaCopia, form, 10);
                                end;
                                4:
                                begin
                                    editarCoberturaPoliza(polizaCopia.cobertura, form, 4, confirmado, polizaCopia);
                                    if confirmado then
                                    begin
                                        form.completados[4] := true;
                                        recalcularMontosPoliza(polizaCopia);
                                    end;
                                    dibujarFilaPoliza(polizaCopia, form, 4);
                                    dibujarFilaPoliza(polizaCopia, form, 7);
                                    dibujarFilaPoliza(polizaCopia, form, 8);
                                    dibujarFilaPoliza(polizaCopia, form, 10);
                                end;
                                5:
                                begin
                                    editarFechaPoliza(polizaCopia.fecha.vigenciaDesde, form, 5, confirmado, polizaCopia);
                                    if confirmado then
                                    begin
                                        form.completados[5] := true;
                                        recalcularMontosPoliza(polizaCopia);
                                    end;
                                    dibujarFilaPoliza(polizaCopia, form, 5);
                                    dibujarFilaPoliza(polizaCopia, form, 7);
                                    dibujarFilaPoliza(polizaCopia, form, 8);
                                    dibujarFilaPoliza(polizaCopia, form, 10);
                                end;
                                6:
                                begin
                                    editarFechaPoliza(polizaCopia.fecha.vigenciaHasta, form, 6, confirmado, polizaCopia);
                                    if confirmado then
                                    begin
                                        form.completados[6] := true;
                                        recalcularMontosPoliza(polizaCopia);
                                    end;
                                    dibujarFilaPoliza(polizaCopia, form, 6);
                                    dibujarFilaPoliza(polizaCopia, form, 7);
                                    dibujarFilaPoliza(polizaCopia, form, 8);
                                    dibujarFilaPoliza(polizaCopia, form, 10);
                                end;
                                10:
                                begin
                                    if todosCompletadosPoliza(form) then
                                    begin
                                        recalcularMontosPoliza(polizaCopia);
                                        poliza := polizaCopia;

                                        if modo = modoAltaPoliza then
                                        begin
                                            //Se busca en el archivo, se extrae el perfil, se incrementa su cantidad de pólizas, y se vuelve a guardar.
                                            registrarPoliza(fPol, poliza); 
                                            searchedPos := buscarPosicionClientePorDNI(arbolDeClientes, poliza.dni);
                                            clienteTemp := buscarDatosCliente(archivoDeClientes, searchedPos); //Agregar ArchivoDeClientes y arbolDeClientes.
                                            inc(clienteTemp.cantPol);
                                            modificarClienteEnArbolOrdDNI(arbolDeClientes, clienteTemp);
                                            escribirArchivoClientes(archivoDeClientes, searchedPos, clienteTemp);
                                        end
                                        else
                                            guardarPoliza(fPol, indiceRegistro, poliza);

                                        registrado := true;
                                        salir := true;
                                    end;
                                end;
                            end;
                    end;
                until salir;

                ClrScr;
            end;
        end;

        procedure menuVisualizacionPoliza(var ArchivoDeClientes : tArchivoClientes; var arbolDeClientes : tArbolClientes; var fPol : tArchivoPolizas; indiceRegistro : Integer; var poliza : datosPoliza);
        var
            form : registroFormularioPoliza;
            k : tecla;
            salir : Boolean;
            menuOpciones : registroMenu;
            seleccionOpcion : Integer;
            menuConfirmacion : registroMenu;
            selConf, searchedPos : Integer;
            clienteTemp : datosCliente;
        begin
            inicializarFormularioPoliza(form, modoVerPoliza);
            salir := false;
            ClrScr;
            dibujarFormularioPolizaCompleto(poliza, form);

            repeat
                k := leerTecla;
                case k of
                    escape: salir := true;
                    enter:
                    begin
                        inicializarMenu(menuOpciones);
                        agregarOpcion(menuOpciones, 'Modificar datos');
                        if poliza.estado then
                            agregarOpcion(menuOpciones, 'Dar de baja')
                        else
                            agregarOpcion(menuOpciones, 'Dar de alta');
                        
                        seleccionOpcion := 1;

                        menuHorizontal('Seleccione una opcion para la poliza', menuOpciones, seleccionOpcion, 34, 1, 0, 12);
                        limpiarConsolaEn(menuOpciones.ventana);

                        case seleccionOpcion of
                            1: menuFormularioPoliza(ArchivoDeClientes, arbolDeClientes, fPol, form.ventana, modoEditarPoliza, indiceRegistro, poliza.DNI, poliza.patente, poliza, polizaRegistrada);
                            2:
                            begin
                                inicializarMenu(menuConfirmacion);
                                agregarOpcion(menuConfirmacion, 'Si');
                                agregarOpcion(menuConfirmacion, 'No');
                                selConf := 1;
                                
                                if poliza.estado then
                                    menuHorizontal('Esta seguro que desea dar de baja?', menuConfirmacion, selConf, 30, 1, 0, 12)
                                    
                                else
                                begin
                                    menuHorizontal('Esta seguro que desea dar de alta?', menuConfirmacion, selConf, 30, 1, 0, 12);
                                    {if selConf = 1 then
                                    begin
                                        searchedPos := buscarPosicionClientePorDNI(arbolDeClientes, poliza.dni);
                                        clienteTemp := buscarDatosCliente(archivoDeClientes,searchedPos);
                                        inc(clienteTemp.cantPol);
                                        modificarClienteEnArbolOrdDNI(arbolDeClientes, clienteTemp);  
                                        escribirArchivoClientes(archivoDeClientes, searchedPos, clienteTemp);
                                    end;}
                                end;
                                    
                                limpiarConsolaEn(menuConfirmacion.ventana);

                                if (selConf = 1) and (not poliza.estado) then
                                begin
                                    poliza.estado := not poliza.estado;
                                    guardarPoliza(fPol, indiceRegistro, poliza);

                                    searchedPos := buscarPosicionClientePorDNI(arbolDeClientes, poliza.dni);
                                    clienteTemp := buscarDatosCliente(archivoDeClientes,searchedPos); //Agregar ArchivoDeClientes y arbolDeClientes.
                                    inc(clienteTemp.cantPol);
                                    modificarClienteEnArbolOrdDNI(arbolDeClientes, clienteTemp);  
                                    escribirArchivoClientes(archivoDeClientes, searchedPos, clienteTemp);
                                end 
                                else if (selConf = 1) and (poliza.estado) then
                                begin
                                    poliza.estado := not poliza.estado;
                                    guardarPoliza(fPol, indiceRegistro, poliza);

                                    searchedPos := buscarPosicionClientePorDNI(arbolDeClientes, poliza.dni);
                                    clienteTemp := buscarDatosCliente(archivoDeClientes,searchedPos); //Agregar ArchivoDeClientes y arbolDeClientes.
                                    dec(clienteTemp.cantPol);
                                    modificarClienteEnArbolOrdDNI(arbolDeClientes, clienteTemp);  
                                    escribirArchivoClientes(archivoDeClientes, searchedPos, clienteTemp);
                                end;
                            end;
                        end;
                        
                        ClrScr;
                        dibujarFormularioPolizaCompleto(poliza, form);
                    end;
                end;
            until salir;
            ClrScr;
        end;

    begin
        GetDate(a,m,d,wD);
        aActual := a;
        ingresarDniPatenteFormulario(dniStr, patenteStr, stop, aPolizas, fPolizas);

        if not stop then
        begin
            dniStr := completarCeros(dniStr);

            asegurarArbolPolizas(aPolizas, fPolizas);
            indicePoliza := buscarPosicionPoliza(aPolizas, dniStr, patenteStr);

            if indicePoliza = -1 then
                begin
                    asegurarArbolClientesOrdDNI(aClientes, fClientes);
                    indiceCliente := buscarPosicionClientePorDNI(aClientes, dniStr);
                    
                    if indiceCliente <> -1 then
                    begin
                        cliente := buscarDatosCliente(fClientes, indiceCliente);
                        
                        if cliente.estado then
                            menuFormularioPoliza(fClientes, aClientes, fPolizas, auxWindInfo, modoAltaPoliza, -1, dniStr, patenteStr, poliza, polizaRegistrada)
                        else
                        begin
                            ClrScr;
                            inicializarMenu(menuActual);
                            agregarOpcion(menuActual, 'Aceptar');
                            seleccionActual := 1;
                            menuHorizontal('El cliente no esta activo. Volviendo...', menuActual, seleccionActual, 45, 1, 0, 0);
                        end;
                    end
                    else
                    begin
                        ClrScr;
                        inicializarMenu(menuActual);
                        agregarOpcion(menuActual, 'Aceptar');
                        seleccionActual := 1;
                        menuHorizontal('El cliente con DNI ' + dniStr + ' no existe.', menuActual, seleccionActual, 40, 1, 0, 0);
                    end;
                end
            else
                begin
                    leerArchivoPolizas(fPolizas, indicePoliza, poliza);
                    menuVisualizacionPoliza(fClientes, aClientes, fPolizas, indicePoliza, poliza);
                end;
        end;
    end;

end.