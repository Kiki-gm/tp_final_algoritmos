unit estadisticasUnit;

interface
    uses archivoClientesUnit, crt, listaEstadisticasUnit, archivoPolizasUnit, arbolClientesUnit, arbolPolizasUnit, tiposUnit, clientesUnit, polizasUnit, verificacionUnit, interfazDeUsuarioUnit;

    procedure estadisticas(var archivoClientes : tArchivoClientes; var archivoPolizas : tArchivoPolizas; var arbolClientes : tArbolClientes; var arbolPolizas : tArbolPolizas);

implementation

    procedure acumularEnListaEstadisticas(var l : tListaEst; clave : LongInt; etiqueta : String;
                            deltaCant : LongInt; deltaMonto : Real);
    var
        dato : tDatoEst;
        enc : Boolean;
    begin
        buscarListaEstadisticas(l, clave, enc);
        if enc then
        begin
            recuperarListaEstadisticas(l, dato);
            dato.cantidad := dato.cantidad + deltaCant;
            dato.monto := dato.monto + deltaMonto;
            modificarListaEstadisticas(l, dato);
        end
        else
        begin
            dato.clave := clave;
            dato.etiqueta := etiqueta;
            dato.cantidad := deltaCant;
            dato.monto := deltaMonto;
            agregarOrdenadoListaEstadisticas(l, dato);
        end;
    end;

    procedure precargarCoberturas(var l : tListaEst);
    var
        cov : tipoCobertura;
    begin
        crearListaEstadisticas(l);
        for cov := Low(tipoCobertura) to High(tipoCobertura) do
            acumularEnListaEstadisticas(l, Ord(cov), obtenerTextoCobertura(cov), 0, 0.0);
    end;

    procedure mostrarAviso(titulo : String);
    var
        m : registroMenu;
        sel, ancho : Integer;
    begin
        inicializarMenu(m);
        agregarOpcion(m, 'Continuar');
        sel := 1;
        ancho := Length(titulo) + 6;
        if ancho < 34 then ancho := 34;
        menuHorizontal(titulo, m, sel, Word(ancho), 1, 0, 0);
        if m.ventana.topLeft.x <> 0 then
            limpiarConsolaEn(m.ventana);
    end;

    procedure escribirFila(var v : infoVentana; fila : Integer; texto : String; color : Byte);
    begin
        v.cursor.x := v.topLeft.x + 2;
        v.cursor.y := v.topLeft.y + 3 + fila;
        limpiarLineaEnVentana(v);
        escribirSeguido(v, texto, color);
        TextColor(White);
    end;

    function parsearFecha(s : String; var f : tFecha) : Boolean;
    var
        d, m, a, i : Integer;
        ok : Boolean;
    begin
        ok := Length(s) = 8;
        i := 1;
        while ok and (i <= 8) do
        begin
            if (s[i] < '0') or (s[i] > '9') then
                ok := false;
            Inc(i);
        end;
        if ok then
        begin
            d := stringToInteger(Copy(s, 1, 2));
            m := stringToInteger(Copy(s, 3, 2));
            a := stringToInteger(Copy(s, 5, 4));
            ok := (a >= 1900) and (a <= 2100) and (m >= 1) and (m <= 12);
            if ok then
                ok := (d >= 1) and (d <= diasDelMes(m, a));
            if ok then
            begin
                f.A := Word(a);
                f.M := m;
                f.D := d;
            end;
        end;
        parsearFecha := ok;
    end;

    procedure leerFechaVentana(titulo : String; var f : tFecha; var cancelado : Boolean);
    var
        v : infoVentana;
        s : String;
        k : tecla;
        listo : Boolean;
    begin
        ClrScr;
        dibujarEscape(false);
        v := dibujarVentana(titulo, 46, 2, 0, 0);
        cancelado := false;
        if v.topLeft.x = 0 then
        begin
            mostrarAviso('Terminal pequena. Agrande la ventana.');
            cancelado := true;
        end
        else
        begin
            s := '';
            listo := false;
            repeat
                escribirFila(v, 1, 'DDMMAAAA: ' + s + '_', White);
                GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);
                k := texto;
                leerSoloNumeros(s, 8, k);
                if k = escape then
                begin
                    cancelado := true;
                    listo := true;
                end
                else if k = enter then
                begin
                    if parsearFecha(s, f) then
                        listo := true
                    else
                        escribirFila(v, 2, 'Fecha invalida. Ingrese 8 digitos.', LightRed);
                end;
            until listo;
        end;
        ClrScr;
    end;

    procedure pedirRangoFechas(var desde, hasta : tFecha; var cancelado : Boolean);
    var
        valido : Boolean;
    begin
        valido := false;
        repeat
            leerFechaVentana('Fecha Desde (Vigencia)', desde, cancelado);
            if cancelado then
                valido := true
            else
            begin
                leerFechaVentana('Fecha Hasta (Vigencia)', hasta, cancelado);
                if cancelado then
                    valido := true
                else if fechaAClave(hasta) < fechaAClave(desde) then
                    mostrarAviso('Fecha Hasta debe ser >= Desde.')
                else
                    valido := true;
            end;
        until valido;
    end;

    procedure mostrarVentanaLista(titulo, colEtiqueta, pie1, pie2 : String;
                                var l : tListaEst; totalCant : LongInt;
                                totalMonto : Real; mostrarMontos : Boolean);
    var
        v : infoVentana;
        dato : tDatoEst;
        pagina, totalPaginas, fila, i : Integer;
        pct : Real;
        k : tecla;
        linea, totStr, pagTxt, txtPie1, txtPie2 : String;
    begin
        ClrScr;
        dibujarEscape(false);
        v := dibujarVentana(titulo, 64, 12, 0, 0);
        if v.topLeft.x = 0 then
            mostrarAviso('Terminal pequena. Agrande la ventana.')
        else
        begin
            totalPaginas := (Integer(dimensionListaEstadisticas(l)) + 7) div 8;
            if totalPaginas < 1 then totalPaginas := 1;
            pagina := 1;

            repeat
                if mostrarMontos then
                    escribirFila(v, 1, ajustarAnchoString(colEtiqueta, 32) + ajustarAnchoString('Vig.', 7) +
                                    ajustarAnchoString('Recaud./mes', 14) + '% Ing', LightBlue)
                else
                    escribirFila(v, 1, ajustarAnchoString(colEtiqueta, 34) + ajustarAnchoString('Cant.', 10) + 'Porcentaje', LightBlue);

                primeroListaEstadisticas(l);
                for i := 1 to (pagina - 1) * 8 do
                    siguienteListaEstadisticas(l);

                fila := 2;
                while (fila <= 9) and (not finListaEstadisticas(l)) do
                begin
                    recuperarListaEstadisticas(l, dato);
                    if mostrarMontos then
                    begin
                        if totalMonto > 0.0 then pct := (dato.monto * 100.0) / totalMonto else pct := 0.0;
                        linea := ajustarAnchoString(dato.etiqueta, 32) + ajustarAnchoString(integerToString(dato.cantidad), 7) +
                                ajustarAnchoString('$' + realToString(dato.monto), 14) + realToString(pct) + '%';
                    end
                    else
                    begin
                        if totalCant > 0 then pct := (dato.cantidad * 100.0) / totalCant else pct := 0.0;
                        linea := ajustarAnchoString(dato.etiqueta, 34) + ajustarAnchoString(integerToString(dato.cantidad), 10) + realToString(pct) + '%';
                    end;
                    escribirFila(v, fila, linea, White);
                    Inc(fila);
                    siguienteListaEstadisticas(l);
                end;
                while fila <= 9 do
                begin
                    escribirFila(v, fila, '', White);
                    Inc(fila);
                end;

                if mostrarMontos then
                    escribirFila(v, 10, ajustarAnchoString('TOTAL', 32) + ajustarAnchoString(integerToString(totalCant), 7) +
                                        ajustarAnchoString('$' + realToString(totalMonto), 14) + '100.00%', LightGreen)
                else
                begin
                    if totalCant > 0 then totStr := '100.00%' else totStr := '0.00%';
                    escribirFila(v, 10, ajustarAnchoString('TOTAL', 34) + ajustarAnchoString(integerToString(totalCant), 10) + totStr, LightGreen);
                end;

                pagTxt := 'Pagina ' + integerToString(pagina) + '/' + integerToString(totalPaginas) + ' (<- ->)';
                if pie1 = '' then
                begin
                    if totalPaginas > 1 then txtPie1 := pagTxt else txtPie1 := '';
                    txtPie2 := pie2;
                end
                else
                begin
                    txtPie1 := pie1;
                    if totalPaginas > 1 then txtPie2 := pagTxt + ' ' + pie2 else txtPie2 := pie2;
                end;
                escribirFila(v, 11, txtPie1, Cyan);
                escribirFila(v, 12, txtPie2, LightGray);
                GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);

                k := leerTecla;
                if totalPaginas > 1 then
                begin
                    if k = izquierda then
                        if pagina > 1 then Dec(pagina) else pagina := totalPaginas
                    else if k = derecha then
                        if pagina < totalPaginas then Inc(pagina) else pagina := 1;
                end;
            until (k = escape) or (k = enter);
        end;
        ClrScr;
    end;

    { D1: Cuenta polizas emitidas por cobertura entre dos fechas y las muestra en ventana. }
    procedure estadisticaCoberturas(var fPol : tArchivoPolizas);
    var
        desde, hasta : tFecha;
        cancelado : Boolean;
        l : tListaEst;
        i : Integer;
        cDesde, cHasta, cPol, total : LongInt;
        p : datosPoliza;
    begin
        pedirRangoFechas(desde, hasta, cancelado);
        if not cancelado then
        begin
            precargarCoberturas(l);
            total := 0;
            cDesde := fechaAClave(desde);
            cHasta := fechaAClave(hasta);
            for i := 0 to ultimaLineaArchivoPolizas(fPol) do
            begin
                leerArchivoPolizas(fPol, Cardinal(i), p);
                cPol := fechaAClave(p.fecha.vigenciaDesde);
                if (cPol >= cDesde) and (cPol <= cHasta) then
                begin
                    acumularEnListaEstadisticas(l, Ord(p.cobertura), obtenerTextoCobertura(p.cobertura), 1, 0.0);
                    Inc(total);
                end;
            end;
            mostrarVentanaLista('Polizas emitidas por cobertura', 'Cobertura',
                                'Periodo: ' + fechaAStr(desde) + ' al ' + fechaAStr(hasta),
                                '', l, total, 0.0, false);
            liberarListaEstadisticas(l);
        end;
    end;

    { D2: Calcula el porcentaje de cartera vigente por año de fabricacion del vehiculo. }
    procedure estadisticaAnios(var fPol : tArchivoPolizas);
    var
        l : tListaEst;
        i : Integer;
        total : LongInt;
        p : datosPoliza;
    begin
        crearListaEstadisticas(l);
        total := 0;
        for i := 0 to ultimaLineaArchivoPolizas(fPol) do
        begin
            leerArchivoPolizas(fPol, Cardinal(i), p);
            if p.estado then
            begin
                acumularEnListaEstadisticas(l, p.yearVehicle, integerToString(p.yearVehicle), 1, 0.0);
                Inc(total);
            end;
        end;
        if total = 0 then
        begin
            ClrScr;
            mostrarAviso('No hay polizas vigentes registradas.');
        end
        else
            mostrarVentanaLista('Cartera vigente por año', 'año vehiculo', '', '', l, total, 0.0, false);
        liberarListaEstadisticas(l);
    end;

    { D3: Clasifica los clientes activos en los 5 rangos etarios respecto a hoy. }
    procedure estadisticaEdades(var fCli : tArchivoClientes);
    var
        l : tListaEst;
        i, edad : Integer;
        clave, totalAct, totalReg : LongInt;
        c : datosCliente;
    begin
        crearListaEstadisticas(l);
        acumularEnListaEstadisticas(l, 1, 'Menores de 30 anios', 0, 0.0);
        acumularEnListaEstadisticas(l, 2, 'De 30 a 39 anios', 0, 0.0);
        acumularEnListaEstadisticas(l, 3, 'De 40 a 49 anios', 0, 0.0);
        acumularEnListaEstadisticas(l, 4, 'De 50 a 59 anios', 0, 0.0);
        acumularEnListaEstadisticas(l, 5, '60 anios o mas', 0, 0.0);

        totalAct := 0;
        totalReg := 0;
        for i := 0 to ultimaLineaArchivoClientes(fCli) do
        begin
            leerArchivoClientes(fCli, Cardinal(i), c);
            Inc(totalReg);
            if c.estado then
            begin
                Inc(totalAct);
                edad := calcularEdad(c.fechaDeNacimiento);
                if edad < 30 then clave := 1
                else if edad < 40 then clave := 2
                else if edad < 50 then clave := 3
                else if edad < 60 then clave := 4
                else clave := 5;
                acumularEnListaEstadisticas(l, clave, '', 1, 0.0);
            end;
        end;
        if totalAct = 0 then
        begin
            ClrScr;
            mostrarAviso('No hay clientes activos registrados.');
        end
        else
            mostrarVentanaLista('Cartera por edad de clientes', 'Rango de edad',
                                'Registrados totales: ' + integerToString(totalReg),
                                '', l, totalAct, 0.0, false);
        liberarListaEstadisticas(l);
    end;

    { D4 (Libre): Calcula recaudacion mensual estimada por cobertura y alertas de vencimiento. }
    procedure estadisticaRecaudacion(var fPol : tArchivoPolizas);
    var
        l : tListaEst;
        hoy : tFecha;
        i : Integer;
        claveHoy, claveHasta, total, porVencer30, vencidas : LongInt;
        totalMonto : Real;
        p : datosPoliza;
    begin
        precargarCoberturas(l);
        hoy := fechaActual;
        claveHoy := fechaAClave(hoy);
        total := 0;
        totalMonto := 0.0;
        porVencer30 := 0;
        vencidas := 0;

        for i := 0 to ultimaLineaArchivoPolizas(fPol) do
        begin
            leerArchivoPolizas(fPol, Cardinal(i), p);
            if p.estado then
            begin
                Inc(total);
                totalMonto := totalMonto + p.valorCuota;
                acumularEnListaEstadisticas(l, Ord(p.cobertura), obtenerTextoCobertura(p.cobertura), 1, p.valorCuota);
                claveHasta := fechaAClave(p.fecha.vigenciaHasta);
                if claveHasta < claveHoy then
                    Inc(vencidas)
                else if diferenciaEntreFechas(hoy, p.fecha.vigenciaHasta) <= 30 then
                    Inc(porVencer30);
            end;
        end;
        if total = 0 then
        begin
            ClrScr;
            mostrarAviso('No hay polizas activas registradas.');
        end
        else
            mostrarVentanaLista('Recaudacion mensual y vencimientos', 'Cobertura',
                                'Prom: $' + realToString(totalMonto / total) + ' | Venc 30d: ' +
                                integerToString(porVencer30) + ' | Vencidas: ' + integerToString(vencidas),
                                l, total, totalMonto, true);
        liberarListaEstadisticas(l);
    end;

    procedure estadisticas(var archivoClientes : tArchivoClientes; var archivoPolizas : tArchivoPolizas; var arbolClientes : tArbolClientes; var arbolPolizas : tArbolPolizas);
    var
        menu : registroMenu;
        seleccion : Integer;
    begin
        inicializarMenu(menu);
        agregarOpcion(menu, 'Polizas emitidas por cobertura (entre fechas)');
        agregarOpcion(menu, 'Porcentaje de cartera por año del vehiculo');
        agregarOpcion(menu, 'Distribucion de cartera por edades de clientes');
        agregarOpcion(menu, 'Recaudacion mensual estimada y vencimientos (Libre)');

        seleccion := 1;
        repeat
            ClrScr;
            menuVertical('Menu Estadisticas', menu, seleccion, 0, 0);
            case seleccion of
                1: estadisticaCoberturas(archivoPolizas);
                2: estadisticaAnios(archivoPolizas);
                3: estadisticaEdades(archivoClientes);
                4: estadisticaRecaudacion(archivoPolizas);
            end;
        until seleccion = -1;
        ClrScr;
    end;

end.
