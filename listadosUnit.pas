unit listadosUnit;
{$codepage UTF8}

interface
    uses crt, archivoPolizasUnit, archivoClientesUnit, clientesUnit, polizasUnit, arbolClientesUnit, arbolPolizasUnit, tiposUnit, tablasUnit, interfazDeUsuarioUnit, verificacionUnit;

    procedure listados(var archivoDeClientes : tArchivoClientes; var archivoDePolizas : tArchivoPolizas; var arbolClientesDNI : tArbolClientes; var arbolClientesAyN : tArbolClientes; var arbolPolizas : tArbolPolizas);


implementation

    procedure listados(var archivoDeClientes : tArchivoClientes; var archivoDePolizas : tArchivoPolizas; var arbolClientesDNI : tArbolClientes; var arbolClientesAyN : tArbolClientes; var arbolPolizas : tArbolPolizas);
       
        procedure listadoClientesOrdAyN(var archivoDeClientes : tArchivoClientes; var archivoDePolizas : tArchivoPolizas; var arbolClientesDNI : tArbolClientes);
        const
            cantColumnas = 5;
        var
            regT : registroTabla;
            i : integer;
            cliente : datosCliente;
        begin
            i := 0;
            cargarArbolClientesOrdAyN(arbolClientesDNI, archivoDeClientes); //Probablemente acoplamiento. Considerar remover después.
            inicializarTabla(regT, cantColumnas);
            cargarTitulo(regT, 0, 'Apellido y Nombre');
            cargarTitulo(regT, 1,'DNI');
            cargarTitulo(regT, 2,'Dirección');
            cargarTitulo(regT, 3,'Teléfono');
            cargarTitulo(regT, 4,'E-Mail');

            iniciarRecorridoArbolClientes(arbolClientesDNI);
            while hayActualArbolClientes(arbolClientesDNI) do
            begin
                cliente := obtenerClienteActualArbolClientes(arbolClientesDNI);
                cargarEnCelda(regT, i, 0, cliente.apellidoYNombres);
                cargarEnCelda(regT, i, 1, cliente.DNI);
                cargarEnCelda(regT, i, 2, cliente.direccion);
                cargarEnCelda(regT, i, 3, cliente.celular);
                cargarEnCelda(regT, i, 4, cliente.email);
                Inc(i);
                avanzarArbolClientes(arbolClientesDNI);
            end;

            mostrarTabla(regT);
            liberarTabla(regT);
        end;

        procedure listadoPolizasCliente(var archivoDeClientes : tArchivoClientes; var archivoDePolizas : tArchivoPolizas; var arbolClientesDNI : tArbolClientes; var arbolPolizasDNIPat : tArbolPolizas);
        const
            cantColumnas = 7;

        var
            ventanaActual : infoVentana;
            menuActual : registroMenu;
            regT : registroTabla;
            cliente : datosCliente;
            poliza : datosPoliza;
            teclaPresionada : tecla;
            dni : tDNI;
            AyN : tApellidoYNombres;
            i, seleccionActual : integer;
            tempString, tempString2, cobertura : String;
            year1, year2, month1, month2, day1, day2 : String[4];
            stop, encontrado : Boolean;
            numR : Real;

        begin
            ClrScr;
            tempString := '';
            fillchar(cliente, sizeof(cliente),#0);
            stop := false;
            encontrado := false;
            dibujarEscape(false);
            ventanaActual := dibujarVentana('Listado de Pólizas', 24, 1, 0, 0);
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

                cargarArbolClientesOrdDNI(arbolClientesDNI, archivoDeClientes);
                
                obtenerClienteDeArbolOrdDNI(arbolClientesDNI, tempstring, cliente, encontrado);

                if not encontrado then
                begin
                    ClrScr;
                    inicializarMenu(menuActual);
                    agregarOpcion(menuActual, 'Salir');
                    seleccionActual := 1;
                    menuHorizontal('El DNI ' + tempString  + ' no esta registrado', menuActual, seleccionActual, 30, 1, 0, 0);
                    writeln('WeeWoo');
                end
                else
                begin
                    AyN := cliente.apellidoYNombres;
                    dni := cliente.DNI;
                    i := 0;
                    cargarArbolPolizas(arbolPolizasDNIPat, archivoDePolizas);
                    inicializarTabla(regT, cantColumnas);
                    cargarTitulo(regT, 0,'Número de Póliza');
                    cargarTitulo(regT, 1, 'Cobertura');
                    cargarTitulo(regT, 2,'Marca y Modelo');
                    cargarTitulo(regT, 3,'Año Vehículo');
                    cargarTitulo(regT, 4,'Vigencia');
                    cargarTitulo(regT, 5,'Suma asegurada');
                    cargarTitulo(regT, 6,'Valor de Cuota');

                    iniciarRecorridoArbolPolizas(arbolPolizasDNIPat);
                    while hayActualArbolPolizas(arbolPolizasDNIPat) do
                    begin
                        poliza := obtenerPolizaActualArbolPolizas(arbolPolizasDNIPat);

                        if dni = poliza.DNI then
                        begin
                            Str(poliza.yearVehicle, year1);
                            Str(poliza.cobertura, cobertura);

                            cargarEnCelda(regT, i, 0, poliza.numPol);
                            cargarEnCelda(regT, i, 1, cobertura);
                            cargarEnCelda(regT, i, 2, aplicarMayus(poliza.marca) + ' ' + aplicarMayus(poliza.modelo));
                            cargarEnCelda(regT, i, 3, year1);


                            if poliza.fecha.vigenciaDesde.M < 10 then
                                month1 := numeroConCeros(ord(poliza.fecha.vigenciaDesde.M),2) 
                            else
                                Str(poliza.fecha.vigenciaDesde.M, month1);

                            if poliza.fecha.vigenciaDesde.D < 10 then
                                day1 := numeroConCeros(ord(poliza.fecha.vigenciaDesde.D),2)
                            else
                                Str(poliza.fecha.vigenciaDesde.D, day1);

                            if poliza.fecha.vigenciaHasta.M < 10 then
                                month2 := numeroConCeros(ord(poliza.fecha.vigenciaHasta.M),2)
                            else 
                                Str(poliza.fecha.vigenciaHasta.D, day2);

                            if poliza.fecha.vigenciaHasta.D < 10 then
                                day2 := numeroConCeros(ord(poliza.fecha.vigenciaHasta.D),2) 
                            else 
                                Str(poliza.fecha.vigenciaHasta.M, month2);

                            Str(poliza.fecha.vigenciaDesde.A, year1);
                            Str(poliza.fecha.vigenciaHasta.A, year2);

                            cargarEnCelda(regT, i, 4, day1 + '/' + month1 + '/' + year1 + ' --- ' + day2 + '/' + month2 + '/' + year2);

                            //Transformando el real en un String con dos decimales
                            numR := round(poliza.sumaAsegurada * 100) / 100.0; 
                            Str(numR:0:2, tempString2);

                            cargarEnCelda(regT, i, 5, '$' + tempString2);

                            numR := round(poliza.valorCuota * 100) / 100.0;
                            Str(numR:0:2, tempString2);

                            cargarEnCelda(regT, i, 6, '$' + tempString2);
                            Inc(i);
                        end;

                        avanzarArbolPolizas(arbolPolizasDNIPat);  

                    end;
                    
                    //mostrarCabecera(AyN, DNI);  ---------------> Recordar hacer.
                    mostrarTabla(regT);
                    liberarTabla(regT);
                end;
            end; 
        end;


    begin
        listadoPolizasCliente(archivoDeClientes, archivoDePolizas, arbolClientesDNI, arbolPolizas);
    end;

end.