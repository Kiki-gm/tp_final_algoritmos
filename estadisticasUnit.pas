unit estadisticasUnit;
{$codepage UTF8}

interface
    uses archivoClientesUnit, crt, listaEstadisticasUnit, archivoPolizasUnit, arbolClientesUnit, arbolPolizasUnit, tiposUnit, clientesUnit, polizasUnit, verificacionUnit, interfazDeUsuarioUnit;

    procedure estadisticas(var archivoClientes : tArchivoClientes; var archivoPolizas : tArchivoPolizas; var arbolClientes : tArbolClientes; var arbolPolizas : tArbolPolizas);

implementation

    const
        minAFecha = 1900;
        maxAFecha = 2100;

    procedure acumularEnListaEstadisticas(var l : tListaEst; clave : LongInt; etiqueta : String; deltaCant : LongInt; deltaMonto : Real);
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

    procedure dibujarFilaFecha(v : infoVentana; d, m, a, campo : Integer);
    var
        colorD, colorM, colorA : Byte;
    begin
        v.cursor.x := v.topLeft.x + 2;
        v.cursor.y := v.topLeft.y + 4;
        limpiarLineaEnVentana(v);

        colorD := Cyan;
        colorM := Cyan;
        colorA := Cyan;
        if campo = 1 then colorD := Yellow;
        if campo = 2 then colorM := Yellow;
        if campo = 3 then colorA := Yellow;

        escribirSeguido(v, 'Fecha: ', White);
        escribirSeguido(v, numeroConCeros(d, 2), colorD);
        escribirSeguido(v, '/', Cyan);
        escribirSeguido(v, numeroConCeros(m, 2), colorM);
        escribirSeguido(v, '/', Cyan);
        escribirSeguido(v, numeroConCeros(a, 4), colorA);
        TextColor(White);
        GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);
    end;

    procedure leerFechaVentana(titulo : String; var f : tFecha; minimo : tFecha; usarMinimo : Boolean; var cancelado : Boolean);
    var
        v : infoVentana;
        k : tecla;
        candidata : tFecha;
        d, m, a, campo : Integer;
        listo, hayError : Boolean;
    begin
        ClrScr;
        Cursoroff;
        dibujarEscape(false);
        v := dibujarVentana(titulo, 40, 1, 0, 0);
        cancelado := false;
        if v.topLeft.x = 0 then
        begin
            mostrarAviso('Terminal pequena. Agrande la ventana.');
            cancelado := true;
        end
        else
        begin
            d := f.D;
            m := f.M;
            a := f.A;
            if a < minAFecha then a := minAFecha;
            if a > maxAFecha then a := maxAFecha;
            campo := 1;
            listo := false;
            hayError := false;
            repeat
                if d > diasDelMes(m, a) then
                    d := diasDelMes(m, a);
                dibujarFilaFecha(v, d, m, a, campo);
                k := leerTecla;
                if hayError then
                begin
                    escribirFila(v, 2, '', White);
                    hayError := false;
                end;

                case k of
                    izquierda:
                        if campo > 1 then Dec(campo);
                    derecha:
                        if campo < 3 then Inc(campo);
                    arriba:
                        case campo of
                            1: begin Inc(d); if d > diasDelMes(m, a) then d := 1; end;
                            2: begin Inc(m); if m > 12 then m := 1; end;
                            3: if a < maxAFecha then Inc(a);
                        end;
                    abajo:
                        case campo of
                            1: begin Dec(d); if d < 1 then d := diasDelMes(m, a); end;
                            2: begin Dec(m); if m < 1 then m := 12; end;
                            3: if a > minAFecha then Dec(a);
                        end;
                    escape:
                    begin
                        cancelado := true;
                        listo := true;
                    end;
                    enter:
                    begin
                        if d > diasDelMes(m, a) then
                            d := diasDelMes(m, a);
                        candidata.D := d;
                        candidata.M := m;
                        candidata.A := a;
                        if usarMinimo and (fechaAClave(candidata) < fechaAClave(minimo)) then
                        begin
                            escribirFila(v, 2, 'Hasta no puede ser anterior a Desde', LightRed);
                            hayError := true;
                        end
                        else
                        begin
                            f := candidata;
                            listo := true;
                        end;
                    end;
                end;
            until listo;
        end;
        ClrScr;
        Cursoroff;
    end;

    procedure pedirRangoFechas(var desde, hasta : tFecha; var cancelado : Boolean);
    begin
        desde := fechaActual;
        leerFechaVentana('Fecha Desde (Vigencia)', desde, desde, false, cancelado);
        if not cancelado then
        begin
            hasta := desde;
            leerFechaVentana('Fecha Hasta (Vigencia)', hasta, desde, true, cancelado);
        end;
    end;

    function porcentaje(parte, total : Real) : Real;
    begin
        if total > 0.0 then
            porcentaje := (parte * 100.0) / total
        else
            porcentaje := 0.0;
    end;

    function textoPorcentaje(parte, total : Real) : String;
    begin
        textoPorcentaje := realToString(porcentaje(parte, total)) + '%';
    end;

    procedure abrirVentanaEstadistica(titulo : String; ancho, filas : Word; var v : infoVentana; var ok : Boolean);
    begin
        ClrScr;
        Cursoroff;
        dibujarEscape(false);
        v := dibujarVentana(titulo, ancho, filas, 0, 0);
        ok := v.topLeft.x <> 0;
        if not ok then
            mostrarAviso('Terminal pequena. Agrande la ventana.');
    end;

    procedure esperarSalida;
    var
        k : tecla;
    begin
        GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);
        repeat
            k := leerTecla;
        until (k = escape) or (k = enter);
        ClrScr;
        Cursoroff;
    end;

    { Ventana D1 }
    procedure ventanaCoberturas(var l : tListaEst; total : LongInt; desde, hasta : tFecha);
    var
        v : infoVentana;
        dato : tDatoEst;
        n, fila : Integer;
        ok : Boolean;
    begin
        n := Integer(dimensionListaEstadisticas(l));
        abrirVentanaEstadistica('Polizas emitidas por cobertura', 54, 1 + n + 1 + 1, v, ok);
        if ok then
        begin
            escribirFila(v, 1, ajustarAnchoString('Cobertura', 32) + ajustarAnchoString('Cant.', 8) + 'Porcentaje', LightBlue);
            fila := 2;
            primeroListaEstadisticas(l);
            while not finListaEstadisticas(l) do
            begin
                recuperarListaEstadisticas(l, dato);
                escribirFila(v, fila, ajustarAnchoString(dato.etiqueta, 32) +
                             ajustarAnchoString(integerToString(dato.cantidad), 8) +
                             textoPorcentaje(dato.cantidad, total), White);
                Inc(fila);
                siguienteListaEstadisticas(l);
            end;
            escribirFila(v, fila, ajustarAnchoString('TOTAL', 32) + ajustarAnchoString(integerToString(total), 8) +
                         textoPorcentaje(total, total), LightGreen);
            escribirFila(v, fila + 1, 'Periodo: ' + fechaAStr(desde) + ' al ' + fechaAStr(hasta), Cyan);
            esperarSalida;
        end;
    end;

    { Ventana D2 }
    procedure ventanaA(var l : tListaEst; total : LongInt);
    var
        v : infoVentana;
        dato : tDatoEst;
        n, filasPag, totalPaginas, pagina, fila, i, filas : Integer;
        k : tecla;
        ok, hayPaginas : Boolean;
    begin
        n := Integer(dimensionListaEstadisticas(l));
        filasPag := n;
        if filasPag > 8 then filasPag := 8;
        if filasPag < 1 then filasPag := 1;
        totalPaginas := (n + filasPag - 1) div filasPag;
        if totalPaginas < 1 then totalPaginas := 1;
        hayPaginas := totalPaginas > 1;

        filas := 1 + filasPag + 1;
        if hayPaginas then Inc(filas);

        abrirVentanaEstadistica('Cartera vigente por año', 40, filas, v, ok);
        if ok then
        begin
            pagina := 1;
            repeat
                escribirFila(v, 1, ajustarAnchoString('Año vehiculo', 14) + ajustarAnchoString('Cant.', 8) + 'Porcentaje', LightBlue);

                primeroListaEstadisticas(l);
                for i := 1 to (pagina - 1) * filasPag do
                    siguienteListaEstadisticas(l);

                fila := 2;
                while (fila <= filasPag + 1) and (not finListaEstadisticas(l)) do
                begin
                    recuperarListaEstadisticas(l, dato);
                    escribirFila(v, fila, ajustarAnchoString(dato.etiqueta, 14) +
                                 ajustarAnchoString(integerToString(dato.cantidad), 8) +
                                 textoPorcentaje(dato.cantidad, total), White);
                    Inc(fila);
                    siguienteListaEstadisticas(l);
                end;
                while fila <= filasPag + 1 do
                begin
                    escribirFila(v, fila, '', White);
                    Inc(fila);
                end;

                escribirFila(v, filasPag + 2, ajustarAnchoString('TOTAL', 14) + ajustarAnchoString(integerToString(total), 8) +
                             textoPorcentaje(total, total), LightGreen);
                if hayPaginas then
                    escribirFila(v, filasPag + 3, 'Pagina ' + integerToString(pagina) + '/' +
                                 integerToString(totalPaginas) + ' (<- ->)', LightGray);

                GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);
                k := leerTecla;
                if hayPaginas then
                begin
                    if k = izquierda then
                        if pagina > 1 then Dec(pagina) else pagina := totalPaginas
                    else if k = derecha then
                        if pagina < totalPaginas then Inc(pagina) else pagina := 1;
                end;
            until (k = escape) or (k = enter);
            ClrScr;
            Cursoroff;
        end;
    end;

    { Ventana D3 }
    procedure ventanaEdades(var l : tListaEst; totalAct, totalReg : LongInt);
    var
        v : infoVentana;
        dato : tDatoEst;
        n, fila : Integer;
        ok : Boolean;
    begin
        n := Integer(dimensionListaEstadisticas(l));
        abrirVentanaEstadistica('Cartera por edad de clientes', 46, 1 + n + 1 + 1, v, ok);
        if ok then
        begin
            escribirFila(v, 1, ajustarAnchoString('Rango de edad', 22) + ajustarAnchoString('Cant.', 8) + 'Porcentaje', LightBlue);
            fila := 2;
            primeroListaEstadisticas(l);
            while not finListaEstadisticas(l) do
            begin
                recuperarListaEstadisticas(l, dato);
                escribirFila(v, fila, ajustarAnchoString(dato.etiqueta, 22) +
                             ajustarAnchoString(integerToString(dato.cantidad), 8) +
                             textoPorcentaje(dato.cantidad, totalAct), White);
                Inc(fila);
                siguienteListaEstadisticas(l);
            end;
            escribirFila(v, fila, ajustarAnchoString('TOTAL ACTIVOS', 22) + ajustarAnchoString(integerToString(totalAct), 8) +
                         textoPorcentaje(totalAct, totalAct), LightGreen);
            escribirFila(v, fila + 1, 'Registrados totales: ' + integerToString(totalReg), Cyan);
            esperarSalida;
        end;
    end;

    { Ventana D4 }
    procedure ventanaRecaudacion(var l : tListaEst; total : LongInt; totalMonto : Real;
                                 porVencer30, vencidas : LongInt);
    var
        v : infoVentana;
        dato : tDatoEst;
        n, fila : Integer;
        ok : Boolean;
        colorVenc, colorVencidas : Byte;
    begin
        n := Integer(dimensionListaEstadisticas(l));
        abrirVentanaEstadistica('Recaudacion mensual y vencimientos', 64, 1 + n + 1 + 3, v, ok);
        if ok then
        begin
            escribirFila(v, 1, ajustarAnchoString('Cobertura', 32) + ajustarAnchoString('Vig.', 7) +
                         ajustarAnchoString('Recaud./mes', 14) + ajustarAnchoStringPorIzquierda('% Ing', 7), LightBlue);
            fila := 2;
            primeroListaEstadisticas(l);
            while not finListaEstadisticas(l) do
            begin
                recuperarListaEstadisticas(l, dato);
                escribirFila(v, fila, ajustarAnchoString(dato.etiqueta, 32) +
                             ajustarAnchoString(integerToString(dato.cantidad), 7) +
                             ajustarAnchoStringPorIzquierda('$' + realToString(dato.monto), 11) +
                             ajustarAnchoStringPorIzquierda(textoPorcentaje(dato.monto, totalMonto), 9), White);
                Inc(fila);
                siguienteListaEstadisticas(l);



            end;
            escribirFila(v, fila, ajustarAnchoString('TOTAL', 32) + ajustarAnchoString(integerToString(total), 9) +
                         ajustarAnchoString('$' + (realToString(totalMonto)), 11) + '100.00%', LightGreen);

            if porVencer30 > 0 then colorVenc := Yellow else colorVenc := White;
            if vencidas > 0 then colorVencidas := LightRed else colorVencidas := White;
            escribirFila(v, fila + 1, 'Promedio por poliza: $' + realToString(totalMonto / total), Cyan);
            escribirFila(v, fila + 2, 'Vencen en 30 dias: ' + integerToString(porVencer30), colorVenc);
            escribirFila(v, fila + 3, 'Vencidas: ' + integerToString(vencidas), colorVencidas);
            esperarSalida;
        end;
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
            ventanaCoberturas(l, total, desde, hasta);
            liberarListaEstadisticas(l);
        end;
    end;

    { D2: Calcula el porcentaje de cartera vigente por año de fabricacion del vehiculo. }
    procedure estadisticaA(var fPol : tArchivoPolizas);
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
            Cursoroff;
            mostrarAviso('No hay polizas vigentes registradas.');
        end
        else
            ventanaA(l, total);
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
        acumularEnListaEstadisticas(l, 1, 'Menores de 30 años', 0, 0.0);
        acumularEnListaEstadisticas(l, 2, 'De 30 a 39 años', 0, 0.0);
        acumularEnListaEstadisticas(l, 3, 'De 40 a 49 años', 0, 0.0);
        acumularEnListaEstadisticas(l, 4, 'De 50 a 59 años', 0, 0.0);
        acumularEnListaEstadisticas(l, 5, '60 años o mas', 0, 0.0);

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
            Cursoroff;
            mostrarAviso('No hay clientes activos registrados.');
        end
        else
            ventanaEdades(l, totalAct, totalReg);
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
            Cursoroff;
            mostrarAviso('No hay polizas activas registradas.');
        end
        else
            ventanaRecaudacion(l, total, totalMonto, porVencer30, vencidas);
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
        agregarOpcion(menu, 'Recaudacion mensual estimada y vencimientos');

        seleccion := 1;
        repeat
            ClrScr;
            Cursoroff;
            menuVertical('Menu Estadisticas', menu, seleccion, 0, 0);
            case seleccion of
                1: estadisticaCoberturas(archivoPolizas);
                2: estadisticaA(archivoPolizas);
                3: estadisticaEdades(archivoClientes);
                4: estadisticaRecaudacion(archivoPolizas);
            end;
        until seleccion = -1;
        ClrScr;
        Cursoroff;
    end;

end.