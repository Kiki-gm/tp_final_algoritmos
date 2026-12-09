unit listadosUnit;
{$codepage UTF8}

interface
    uses crt, Dos, archivoPolizasUnit, archivoClientesUnit, clientesUnit, polizasUnit, arbolClientesUnit, arbolPolizasUnit, tiposUnit, tablasUnit, interfazDeUsuarioUnit, verificacionUnit;

    procedure listados(var archivoClientes : tArchivoClientes; var archivoPolizas : tArchivoPolizas; var arbolClientes : tArbolClientes; var arbolPolizas : tArbolPolizas);


implementation

    procedure listados(var archivoClientes : tArchivoClientes; var archivoPolizas : tArchivoPolizas; var arbolClientes : tArbolClientes; var arbolPolizas : tArbolPolizas);
    
        procedure listadoClientesOrdAyN(var archivoClientes : tArchivoClientes; var arbolClientes : tArbolClientes);
        const
            cantColumnas = 5;
        var
            regT : registroTabla;
            i : integer;
            cliente : datosCliente;
        begin
            i := 0;
            cargarArbolClientesOrdAyN(arbolClientes, archivoClientes);
            inicializarTabla(regT, cantColumnas);
            encabezadoTabla(regT, 'Listado de clientes');
            cargarTitulo(regT, 0, 'Apellido y Nombre');
            cargarTitulo(regT, 1,'DNI');
            cargarTitulo(regT, 2,'Dirección');
            cargarTitulo(regT, 3,'Teléfono');
            cargarTitulo(regT, 4,'E-Mail');

            iniciarRecorridoArbolClientes(arbolClientes);
            while hayActualArbolClientes(arbolClientes) do
            begin
                cliente := obtenerClienteActualArbolClientes(arbolClientes);
                cargarEnCelda(regT, i, 0, cliente.apellidoYNombres);
                cargarEnCelda(regT, i, 1, cliente.DNI);
                cargarEnCelda(regT, i, 2, cliente.direccion);
                cargarEnCelda(regT, i, 3, cliente.celular);
                cargarEnCelda(regT, i, 4, cliente.email);
                Inc(i);
                avanzarArbolClientes(arbolClientes);
            end;

            mostrarTabla(regT);
            liberarTabla(regT);
        end;

        procedure listadoPolizasCliente(var archivoClientes : tArchivoClientes; var archivoPolizas : tArchivoPolizas; var arbolClientes : tArbolClientes; var arbolPolizas : tArbolPolizas);
        const
            cantColumnas = 6;
        var
            ventanaActual : infoVentana;
            menuActual : registroMenu;
            regT : registroTabla;
            cliente : datosCliente;
            poliza : datosPoliza;
            teclaPresionada : tecla;
            dni : tDNI;
            i, seleccionActual : integer;
            tempString : String;
            year1, year2, month1, month2, day1, day2 : String[4];
            stop, encontrado : Boolean;
        begin
            ClrScr;
            tempString := '';
            inicializarCliente(cliente, '');
            stop := false;
            encontrado := false;
            dibujarEscape(false);
            ventanaActual := dibujarVentana('Listado de Polizas de un Cliente', 36 , 1, 0, 0);
            repeat
                escribirEnVentana(ventanaActual, 'DNI: ' + tempString + ' ');
                GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);

                teclaPresionada := numero;
                leerSoloNumeros(tempString, 8, teclaPresionada);

                if teclaPresionada = escape then
                    stop := true;

                if (teclaPresionada = enter) and esDNI(tempString) then
                    stop := true;
            until stop;

            if teclaPresionada <> escape then
            begin
                tempString := completarCeros(tempString);

                cargarArbolClientesOrdDNI(arbolClientes, archivoClientes);
                
                obtenerClienteDeArbolOrdDNI(arbolClientes, tempstring, cliente, encontrado);

                if not encontrado then
                begin
                    ClrScr;
                    inicializarMenu(menuActual);
                    agregarOpcion(menuActual, 'Salir');
                    seleccionActual := 1;
                    menuHorizontal('El DNI ' + tempString  + ' no esta registrado', menuActual, seleccionActual, 30, 1, 0, 0);
                end
                else
                begin
                    dni := cliente.DNI;
                    i := 0;
                    cargarArbolPolizas(arbolPolizas, archivoPolizas);
                    inicializarTabla(regT, cantColumnas);
                    encabezadoTabla(regT, 'Listado de polizas de ' + tempString);
                    cargarTitulo(regT, 0,'Número de Póliza');
                    cargarTitulo(regT, 1,'Cobertura');
                    cargarTitulo(regT, 2,'Vehículo');
                    cargarTitulo(regT, 3,'Vigencia');
                    cargarTitulo(regT, 4,'Suma asegurada');
                    cargarTitulo(regT, 5,'Valor de Cuota');

                    iniciarRecorridoArbolPolizas(arbolPolizas);
                    poliza := obtenerPolizaActualArbolPolizas(arbolPolizas);
                    while hayActualArbolPolizas(arbolPolizas) and (poliza.DNI <= dni) do
                    begin
                        poliza := obtenerPolizaActualArbolPolizas(arbolPolizas);

                        if dni = poliza.DNI then
                        begin
                            cargarEnCelda(regT, i, 0, poliza.numPol);
                            cargarEnCelda(regT, i, 1, coberturaAString(poliza.cobertura));
                            cargarEnCelda(regT, i, 2, aplicarMayus(poliza.marca) + ' ' + aplicarMayus(poliza.modelo) + ' ' + integerToString(poliza.yearVehicle));

                            day1 := numeroAStringAcotado(poliza.fecha.vigenciaDesde.D,2);
                            month1 := numeroAStringAcotado(poliza.fecha.vigenciaDesde.M,2);
                            year1 := numeroAStringAcotado(poliza.fecha.vigenciaDesde.A,2);
                            day2 := numeroAStringAcotado(poliza.fecha.vigenciaHasta.D,2);
                            month2 := numeroAStringAcotado(poliza.fecha.vigenciaHasta.M,2);
                            year2 := numeroAStringAcotado(poliza.fecha.vigenciaHasta.A,2);

                            cargarEnCelda(regT, i, 3, day1 + '/' + month1 + '/' + year1 + ' - ' + day2 + '/' + month2 + '/' + year2);

                            cargarEnCelda(regT, i, 4, '$' + realAStringRedondeado(poliza.sumaAsegurada,2));
                            cargarEnCelda(regT, i, 5, '$' + realAStringRedondeado(poliza.valorCuota,2));
                            
                            Inc(i);
                        end;

                        avanzarArbolPolizas(arbolPolizas);  
                    end;
                    
                    mostrarTabla(regT);
                    liberarTabla(regT);
                end;
            end; 
        end;

        procedure listadoPolizas(var archivoClientes : tArchivoClientes; var archivoPolizas : tArchivoPolizas; var arbolClientes : tArbolClientes; var arbolPolizas : tArbolPolizas);
        const
            cantColumnas = 4;
        var
            regT : registroTabla;
            i : integer;
            poliza : datosPoliza;
            cliente : datosCliente;
            vehiculoA, cobertura : String;
        begin
            i := 0;
            cargarAArbolPolizasOrdFV(arbolPolizas, archivoPolizas);
            cargarArbolClientesOrdDNI(arbolClientes, archivoClientes);
            inicializarTabla(regT, cantColumnas);
            encabezadoTabla(regT, 'Listado de polizas');
            cargarTitulo(regT, 0, 'N° Poliza');
            cargarTitulo(regT, 1, 'Cliente');
            cargarTitulo(regT, 2, 'Vehiculo');
            cargarTitulo(regT, 3, 'Cobertura');

            iniciarRecorridoArbolPolizas(arbolPolizas);
            while hayActualArbolPolizas(arbolPolizas) do
            begin
                poliza := obtenerPolizaActualArbolPolizas(arbolPolizas);
                leerArchivoClientes(archivoClientes, buscarPosicionClientePorDNI(arbolClientes, poliza.DNI), cliente);

                cargarEnCelda(regT, i, 0, poliza.numPol);
                cargarEnCelda(regT, i, 1, 'DNI: ' + poliza.DNI + ' - Nombre y Apellido: ' + cliente.apellidoYNombres);

                vehiculoA := numeroAStringAcotado(poliza.yearVehicle, 4);
                cargarEnCelda(regT, i, 2, poliza.marca + ' ' + poliza.modelo + ' ' + vehiculoA);
                
                cobertura := coberturaAString(poliza.cobertura);
                cargarEnCelda(regT, i, 3, cobertura);
                
                Inc(i);
                avanzarArbolPolizas(arbolPolizas);
            end;

            mostrarTabla(regT);
            liberarTabla(regT);
        end;

        procedure consultaPorPatente(var archivoClientes : tArchivoClientes; var archivoPolizas : tArchivoPolizas; var arbolClientes : tArbolClientes; var arbolPolizas : tArbolPolizas);
        const
            cantColumnas = 7;
        var
            ventanaActual : infoVentana;
            menuActual : registroMenu;
            cliente : datosCliente;
            poliza : datosPoliza;
            teclaPresionada : tecla;
            seleccionActual : integer;
            patenteIngresada : String;
            stop, encontrado : Boolean;
        begin
            ClrScr;
            patenteIngresada := '';
            inicializarCliente(cliente, '');
            stop := false;
            encontrado := false;
            dibujarEscape(false);
            ventanaActual := dibujarVentana('Consulta por patente', 24, 1, 0, 0);
            repeat
                escribirEnVentana(ventanaActual, 'Patente: ' + patenteIngresada + ' ');
                GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);

                teclaPresionada := numero;
                leerSoloTexto(patenteIngresada, 7, teclaPresionada);

                if teclaPresionada = escape then
                    stop := true;

                if (teclaPresionada = enter) and esPatente(patenteIngresada) then
                    stop := true;
            until stop;

            if teclaPresionada <> escape then
            begin
                patenteIngresada := UpCase(patenteIngresada);

                cargarAArbolPolizasOrdPatente(arbolPolizas, archivoPolizas);
                
                obtenerPolizaArbolPolizasOrdPatente(arbolPolizas, patenteIngresada, poliza, encontrado);

                if not encontrado then
                begin
                    ClrScr;
                    inicializarMenu(menuActual);
                    agregarOpcion(menuActual, 'Salir');
                    seleccionActual := 1;
                    menuHorizontal('La patente ' + patenteIngresada  + ' no esta registrada', menuActual, seleccionActual, 30, 1, 0, 0);
                end
                else
                begin
                    cargarArbolClientesOrdDNI(arbolClientes, archivoClientes);
                    obtenerClienteDeArbolOrdDNI(arbolClientes, poliza.DNI, cliente, encontrado);

                    ClrScr;

                    ventanaActual := dibujarVentana('Poliza con patente: ' + patenteIngresada, 50, 10, 0, 0);

                    {
                     Declaramos explícitamente como shortString, porque sino Pascal patalea, confundiéndolo con un UnicodeString, 
                     y provocando que escribirEnVentana vomite.
                    }

                    escribirEnVentana(ventanaActual, ShortString('N° Poliza: ') + poliza.numPol);

                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual, ShortString('DNI: ') + poliza.DNI);

                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual, ShortString('Cliente: ') + cliente.apellidoYNombres);

                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual, ShortString('Vigente desde: ') + integerToString(poliza.fecha.vigenciaDesde.D) + '/' + integerToString(poliza.fecha.vigenciaDesde.M) + '/' + integerToString(poliza.fecha.vigenciaDesde.A));

                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual, ShortString('Vigente hasta: ') + integerToString(poliza.fecha.vigenciaHasta.D) + '/' + integerToString(poliza.fecha.vigenciaHasta.M) + '/' + integerToString(poliza.fecha.vigenciaHasta.A));

                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual, ShortString('Vehículo: ') + poliza.marca + ' ' + poliza.modelo + ' ' + integerToString(poliza.yearVehicle));

                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual, ShortString('Suma asegurada: $') + realAStringRedondeado(poliza.sumaAsegurada, 2));

                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual, ShortString('Valor cuota: $') + realAStringRedondeado(poliza.valorCuota, 2));

                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual, ShortString('Tipo de cobertura: ') + coberturaAString(poliza.cobertura));

                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual, ShortString('Estado: ') + estadoAString(poliza.estado));

                    ReadKey;
                end;
            end; 
        end;

        procedure generarArchivo(var archivoPolizas : tArchivoPolizas);
        var 
            archivoDeSalida : TextFile;
            ventanaActual : infoVentana;
            menuActual : registroMenu;
            poliza : datosPoliza;
            teclaPresionada : tecla;
            seleccionActual : integer;
            fecha, hora, numPolIngresado : String;
            stop, encontrado : Boolean;
            a, mon, d, wD, h, min, s, mS, temp : Word;
        begin
            ClrScr;
            numPolIngresado := '';
            stop := false;
            encontrado := false;
            dibujarEscape(false);
            ventanaActual := dibujarVentana('Generacion de archivo', 48, 1, 0, 0);
            repeat
                escribirEnVentana(ventanaActual,  ShortString('N° de poliza: ') + numPolIngresado + ' ');
                GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);

                teclaPresionada := numero;
                leerSoloTexto(numPolIngresado, 32, teclaPresionada);

                if teclaPresionada = escape then
                    stop := true;

                if (teclaPresionada = enter) and esNumero(numPolIngresado) then
                    stop := true;
            until stop;

            if teclaPresionada <> escape then
            begin
                numPolIngresado := completarNumPol(numPolIngresado);

                verificarExistenciaNumPol(archivoPolizas, numPolIngresado, encontrado);

                if not encontrado then
                begin
                    ClrScr;
                    inicializarMenu(menuActual);
                    agregarOpcion(menuActual, 'Salir');
                    seleccionActual := 1;
                    menuHorizontal( ShortString('La poliza con N° ') + numPolIngresado  +  ShortString(' no esta registrada'), menuActual, seleccionActual, 30, 1, 0, 0);
                end
                else
                begin
                    ClrScr;

                    inicializarPoliza(poliza);
                    leerArchivoPolizas(archivoPolizas, stringToInteger(numPolIngresado), poliza);

                    ventanaActual := dibujarVentana( ShortString('Datos de póliza N° ') + numPolIngresado, 60, 11, 0, 0);
                    escribirEnVentana(ventanaActual, ShortString('DNI: ') + poliza.DNI);
                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual, ShortString('Vehículo: ') + poliza.marca + ' ' + poliza.modelo + ' ' + integerToString(poliza.yearVehicle));
                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual, ShortString('Patente: ') + poliza.patente);
                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual, ShortString('Vigente desde: ') + integerToString(poliza.fecha.vigenciaDesde.D) + '/' + integerToString(poliza.fecha.vigenciaDesde.M) + '/' + integerToString(poliza.fecha.vigenciaDesde.A));
                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual,  ShortString('Vigente hasta: ') + integerToString(poliza.fecha.vigenciaHasta.D) + '/' + integerToString(poliza.fecha.vigenciaHasta.M) + '/' + integerToString(poliza.fecha.vigenciaHasta.A));
                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual,  ShortString('Suma asegurada: $') + realAStringRedondeado(poliza.sumaAsegurada, 2));
                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual,  ShortString('Valor cuota: $') + realAStringRedondeado(poliza.valorCuota, 2));
                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual,  ShortString('Tipo de cobertura: ') + coberturaAString(poliza.cobertura));
                    avanzarCursorVentana(ventanaActual);
                    escribirEnVentana(ventanaActual,  ShortString('Estado: ') + estadoAString(poliza.estado));
                    avanzarCursorVentana(ventanaActual);
                    avanzarCursorVentana(ventanaActual);

                    GetDate(a,mon,d,wD);
                    GetTime(h,min,s,mS);
                    fecha := numeroConCeros(d,2) + '/' + numeroConCeros(mon,2) + '/' + integerToString(a);
                    hora := numeroConCeros(h,2) + ':' + numeroConCeros(min,2) + ':' + numeroConCeros(s,2);

                    escribirEnVentana(ventanaActual, 'Emitido: ' + fecha + ' a las ' + hora);

                    hora := integerToString(h) + '-' + integerToString(min) + '-' + integerToString(s);

                    {
                     Hay que crear el directorio si es que no existe, porque sino, a Pascal le da diarrea. 
                     Si se crea el archivo archivoDeSalida, con output\ al inicio, pascal automáticamente busca
                     un directorio con ese nombre. Si no existe, ocurrirá un error al hacer rewrite, puesto que 
                     no se podrá encontrar. Por supuesto, hay muchos tipos de errores posibles, pero creo que 
                     ese el único que puede suceder en este caso, por lo que debería andar bien.
                    }
                    Assign(archivoDeSalida, ShortString('output\') + poliza.patente + ShortString('_') + hora + ShortString('.txt'));
                    {$i-}
                    Rewrite(archivoDeSalida);
                    {$i+}

                    if IOResult <> 0 then
                    begin
                        MkDir('output\');
                        Assign(archivoDeSalida, ShortString('output\') + poliza.patente + ShortString('_') + hora + ShortString('.txt'));
                        Rewrite(archivoDeSalida);
                    end;

                    //Se cambian caracteres como 'ó' porque el TextFile no los reconoce y queda algo confuso
                    WriteLn(archivoDeSalida,  ShortString('Datos de poliza Nro ') + numPolIngresado);
                    WriteLn(archivoDeSalida,  ShortString('DNI: ') + poliza.DNI);
                    WriteLn(archivoDeSalida,  ShortString('Vehiculo: ') + poliza.marca + ' ' + poliza.modelo + ' ' + integerToString(poliza.yearVehicle));
                    WriteLn(archivoDeSalida,  ShortString('Patente: ') + poliza.patente);
                    WriteLn(archivoDeSalida,  ShortString('Vigente desde: ') + integerToString(poliza.fecha.vigenciaDesde.D) + '/' + integerToString(poliza.fecha.vigenciaDesde.M) + '/' + integerToString(poliza.fecha.vigenciaDesde.A));
                    WriteLn(archivoDeSalida,  ShortString('Vigente hasta: ') + integerToString(poliza.fecha.vigenciaHasta.D) + '/' + integerToString(poliza.fecha.vigenciaHasta.M) + '/' + integerToString(poliza.fecha.vigenciaHasta.A));
                    WriteLn(archivoDeSalida,  ShortString('Suma asegurada: $') + realAStringRedondeado(poliza.sumaAsegurada, 2));
                    WriteLn(archivoDeSalida,  ShortString('Valor cuota: $') + realAStringRedondeado(poliza.valorCuota, 2));
                    WriteLn(archivoDeSalida,  ShortString('Tipo de cobertura: ') + coberturaAString(poliza.cobertura));
                    WriteLn(archivoDeSalida,  ShortString('Estado: ') + estadoAString(poliza.estado));
                    WriteLn(archivoDeSalida, '');
                    WriteLn(archivoDeSalida,  ShortString('Emitido: ') + fecha + ShortString(' a las ') + hora);

                    Close(archivoDeSalida);

                    ReadKey;
                end;
            end; 
        end;

    var
        menuListados : registroMenu;
        seleccion : Integer;
    begin
        inicializarMenu(menuListados);
        agregarOpcion(menuListados, 'Listado de clientes');
        agregarOpcion(menuListados, 'Listado polizas de un cliente');
        agregarOpcion(menuListados, 'Listado de polizas');
        agregarOpcion(menuListados, 'Consulta por patente');
        agregarOpcion(menuListados, 'Generación de poliza');

        seleccion := 1;

        repeat
            ClrScr;
            seleccion := 1;
            menuVertical('Menu listados', menuListados, seleccion, 0, 0);

            case seleccion of 
                1: listadoClientesOrdAyN(archivoClientes, arbolClientes);
                2: listadoPolizasCliente(archivoClientes, archivoPolizas, arbolClientes, arbolPolizas);
                3: listadoPolizas(archivoClientes, archivoPolizas, arbolClientes, arbolPolizas);
                4: consultaPorPatente(archivoClientes, archivoPolizas, arbolClientes, arbolPolizas);
                5: generarArchivo(archivoPolizas);
            end;

        until seleccion = -1;
    end;

end.