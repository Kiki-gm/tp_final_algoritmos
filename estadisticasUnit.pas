unit estadisticasUnit;

interface

    uses crt, dos, tiposUnit, clientesUnit, polizasUnit, archivoClientesUnit, archivoPolizasUnit, verificacionUnit, interfazDeUsuarioUnit, tablasUnit;

    type
        tConteoCoberturas = array[tipoCobertura] of LongInt;
        tSumaCoberturas = array[tipoCobertura] of Real;

        tAnioCantidad = record
            anio     : Word;
            cantidad : LongInt;
        end;

        tListaAnios = record
            items : array[1..250] of tAnioCantidad;
            cant  : Integer;
        end;

        tRangosEdad = array[1..5] of LongInt;

        tResumenRecaudacion = record
            cantPorCob       : tConteoCoberturas;
            recPorCob        : tSumaCoberturas;
            totalVigentes    : LongInt;
            recaudacionTotal : Real;
            porVencer30      : LongInt;
            vencidasActivas  : LongInt;
        end;

    function fechaActualEstadisticas : tFecha;
    function fechaAClaveEstadisticas(f : tFecha) : LongInt;
    function sumarDiasAFecha(f : tFecha; dias : Integer) : tFecha;
    function calcularEdadCliente(fechaNac, fechaRef : tFecha) : Integer;

    procedure calcularDistribucionCobertura(var fPolizas : tArchivoPolizas; desde, hasta : tFecha;
                                            var conteos : tConteoCoberturas; var total : LongInt);
    procedure calcularCarteraPorAnio(var fPolizas : tArchivoPolizas; var lista : tListaAnios;
                                    var totalVigentes : LongInt);
    procedure calcularDistribucionEdades(var fClientes : tArchivoClientes; fechaRef : tFecha;
                                        var rangos : tRangosEdad; var totalActivos, totalRegistrados : LongInt);
    procedure calcularRecaudacionYVencimientos(var fPolizas : tArchivoPolizas; fechaRef : tFecha;
                                            var resumen : tResumenRecaudacion);

    procedure estadisticaCoberturaEntreFechas(var fPolizas : tArchivoPolizas);
    procedure estadisticaPorcentajeAnioVehiculo(var fPolizas : tArchivoPolizas);
    procedure estadisticaEdadesClientes(var fClientes : tArchivoClientes);
    procedure estadisticaRecaudacionYVencimientos(var fPolizas : tArchivoPolizas);

    procedure estadisticas(var fClientes : tArchivoClientes; var fPolizas : tArchivoPolizas);

implementation

    function fechaActualEstadisticas : tFecha;
    var
        y, m, d, dow : Word;
        f : tFecha;
    begin
        GetDate(y, m, d, dow);
        f.A := y;
        if (m >= 1) and (m <= 12) then f.M := m else f.M := 1;
        if (d >= 1) and (d <= 31) then f.D := d else f.D := 1;
        fechaActualEstadisticas := f;
    end;

    function fechaAClaveEstadisticas(f : tFecha) : LongInt;
    begin
        fechaAClaveEstadisticas := LongInt(f.A) * 10000 + LongInt(f.M) * 100 + LongInt(f.D);
    end;

    function sumarDiasAFecha(f : tFecha; dias : Integer) : tFecha;
    var
        i, d, m, a, maxD : Integer;
        res : tFecha;
    begin
        d := f.D;
        m := f.M;
        a := f.A;
        for i := 1 to dias do
        begin
            Inc(d);
            maxD := diasDelMes(m, a);
            if d > maxD then
            begin
                d := 1;
                if m = 12 then
                begin
                    m := 1;
                    Inc(a);
                end
                else
                    Inc(m);
            end;
        end;
        res.A := Word(a);
        res.M := m;
        res.D := d;
        sumarDiasAFecha := res;
    end;

    function calcularEdadCliente(fechaNac, fechaRef : tFecha) : Integer;
    var
        edad : Integer;
    begin
        if fechaAClaveEstadisticas(fechaRef) <= fechaAClaveEstadisticas(fechaNac) then
        begin
            calcularEdadCliente := 0;
            exit;
        end;

        edad := Integer(fechaRef.A) - Integer(fechaNac.A);
        if (fechaRef.M < fechaNac.M) or ((fechaRef.M = fechaNac.M) and (fechaRef.D < fechaNac.D)) then
            Dec(edad);
        if edad < 0 then
            edad := 0;
        calcularEdadCliente := edad;
    end;

    procedure calcularDistribucionCobertura(var fPolizas : tArchivoPolizas; desde, hasta : tFecha;
                                            var conteos : tConteoCoberturas; var total : LongInt);
    var
        cov : tipoCobertura;
        i, totalPol : LongInt;
        cDesde, cHasta, cPol : LongInt;
        p : datosPoliza;
    begin
        for cov := Low(tipoCobertura) to High(tipoCobertura) do
            conteos[cov] := 0;
        total := 0;

        cDesde := fechaAClaveEstadisticas(desde);
        cHasta := fechaAClaveEstadisticas(hasta);
        if cHasta < cDesde then
            exit;

        totalPol := FileSize(fPolizas);
        if totalPol > 0 then
        begin
            for i := 0 to totalPol - 1 do
            begin
                leerArchivoPolizas(fPolizas, Cardinal(i), p);
                cPol := fechaAClaveEstadisticas(p.fecha.vigenciaDesde);
                if (cPol >= cDesde) and (cPol <= cHasta) then
                begin
                    Inc(conteos[p.cobertura]);
                    Inc(total);
                end;
            end;
        end;
    end;

    procedure calcularCarteraPorAnio(var fPolizas : tArchivoPolizas; var lista : tListaAnios;
                                    var totalVigentes : LongInt);
    var
        totalPol, i : LongInt;
        j, k, idx : Integer;
        encontrado : Boolean;
        aux : tAnioCantidad;
        p : datosPoliza;
    begin
        FillChar(lista, SizeOf(lista), 0);
        lista.cant := 0;
        totalVigentes := 0;

        totalPol := FileSize(fPolizas);
        if totalPol > 0 then
        begin
            for i := 0 to totalPol - 1 do
            begin
                leerArchivoPolizas(fPolizas, Cardinal(i), p);
                if p.estado then
                begin
                    Inc(totalVigentes);
                    encontrado := false;
                    idx := 1;
                    while (idx <= lista.cant) and (not encontrado) do
                    begin
                        if lista.items[idx].anio = p.yearVehicle then
                        begin
                            Inc(lista.items[idx].cantidad);
                            encontrado := true;
                        end;
                        Inc(idx);
                    end;
                    if (not encontrado) and (lista.cant < 250) then
                    begin
                        Inc(lista.cant);
                        lista.items[lista.cant].anio := p.yearVehicle;
                        lista.items[lista.cant].cantidad := 1;
                    end;
                end;
            end;
        end;

        for j := 2 to lista.cant do
        begin
            aux := lista.items[j];
            k := j - 1;
            while (k >= 1) and (lista.items[k].anio > aux.anio) do
            begin
                lista.items[k + 1] := lista.items[k];
                Dec(k);
            end;
            lista.items[k + 1] := aux;
        end;
    end;

    procedure calcularDistribucionEdades(var fClientes : tArchivoClientes; fechaRef : tFecha; var rangos : tRangosEdad; var totalActivos, totalRegistrados : LongInt);
    var
        i : LongInt;
        j, edad : Integer;
        c : datosCliente;
    begin
        for j := 1 to 5 do
            rangos[j] := 0;
        totalActivos := 0;
        totalRegistrados := FileSize(fClientes);

        if totalRegistrados > 0 then
        begin
            for i := 0 to totalRegistrados - 1 do
            begin
                leerArchivoClientes(fClientes, Cardinal(i), c);
                if c.estado then
                begin
                    Inc(totalActivos);
                    edad := calcularEdadCliente(c.fechaDeNacimiento, fechaRef);
                    if edad < 30 then
                        Inc(rangos[1])
                    else if edad < 40 then
                        Inc(rangos[2])
                    else if edad < 50 then
                        Inc(rangos[3])
                    else if edad < 60 then
                        Inc(rangos[4])
                    else
                        Inc(rangos[5]);
                end;
            end;
        end;
    end;

    procedure calcularRecaudacionYVencimientos(var fPolizas : tArchivoPolizas; fechaRef : tFecha; var resumen : tResumenRecaudacion);
    var
        totalPol, i, claveHoy, clave30, claveHasta : LongInt;
        p : datosPoliza;
    begin
        FillChar(resumen, SizeOf(resumen), 0);

        claveHoy := fechaAClaveEstadisticas(fechaRef);
        clave30 := fechaAClaveEstadisticas(sumarDiasAFecha(fechaRef, 30));

        totalPol := FileSize(fPolizas);
        if totalPol > 0 then
        begin
            for i := 0 to totalPol - 1 do
            begin
                leerArchivoPolizas(fPolizas, Cardinal(i), p);
                if p.estado then
                begin
                    Inc(resumen.totalVigentes);
                    Inc(resumen.cantPorCob[p.cobertura]);
                    resumen.recPorCob[p.cobertura] := resumen.recPorCob[p.cobertura] + p.valorCuota;
                    resumen.recaudacionTotal := resumen.recaudacionTotal + p.valorCuota;

                    claveHasta := fechaAClaveEstadisticas(p.fecha.vigenciaHasta);
                    if claveHasta < claveHoy then
                        Inc(resumen.vencidasActivas)
                    else if claveHasta <= clave30 then
                        Inc(resumen.porVencer30);
                end;
            end;
        end;
    end;

    function formatearFecha(f : tFecha) : String;
    begin
        formatearFecha := numeroConCeros(f.D, 2) + '/' + numeroConCeros(f.M, 2) + '/' + numeroConCeros(f.A, 4);
    end;

    function formatearPorcentaje(pct : Real) : String;
    var
        s : String;
    begin
        Str(pct:0:2, s);
        formatearPorcentaje := s + '%';
    end;

    function formatearMonto(m : Real) : String;
    var
        s : String;
    begin
        Str(m:0:2, s);
        formatearMonto := '$' + s;
    end;

    function longIntAString(n : LongInt) : String;
    var
        s : String;
    begin
        Str(n, s);
        longIntAString := s;
    end;

    function barraASCII(pct : Real; ancho : Integer) : String;
    var
        llenos, i : Integer;
        s : String;
    begin
        llenos := Round((pct / 100.0) * ancho);
        if llenos < 0 then llenos := 0;
        if llenos > ancho then llenos := ancho;
        s := '';
        for i := 1 to llenos do
            s := s + '#';
        while Length(s) < ancho do
            s := s + '.';
        barraASCII := s;
    end;

    procedure mostrarAviso(titulo, mensaje : String);
    var
        menuMsg : registroMenu;
        sel, ancho : Integer;
        textoCompleto : String;
    begin
        inicializarMenu(menuMsg);
        if mensaje <> '' then
            textoCompleto := titulo + ': ' + mensaje
        else
            textoCompleto := titulo;
        agregarOpcion(menuMsg, 'Continuar');
        sel := 1;
        ancho := Length(textoCompleto) + 6;
        if ancho < 34 then
            ancho := 34;
        menuHorizontal(textoCompleto, menuMsg, sel, Word(ancho), 1, 0, 0);
        if menuMsg.ventana.topLeft.x <> 0 then
            limpiarConsolaEn(menuMsg.ventana);
    end;

    procedure seleccionarRangoFechas(var desde, hasta : tFecha; var cancelado : Boolean);
    var
        v : infoVentana;
        sel : 1..3;
        campoFecha : 0..3;
        k : tecla;
        salir : Boolean;
        hoy : tFecha;

        procedure dibujarSelector;
        var
            colorBase, cD, cM, cA : Byte;

            procedure dibujarUnaFecha(filaIdx : Integer; etiqueta : String; f : tFecha);
            begin
                v.cursor.x := v.topLeft.x + 2;
                v.cursor.y := v.topLeft.y + 4 + filaIdx - 1;
                limpiarLineaEnVentana(v);

                if sel = filaIdx then colorBase := Cyan else colorBase := White;
                if (sel = filaIdx) and (campoFecha > 0) then
                    escribirSeguido(v, '> [EDIT] ', colorBase)
                else if sel = filaIdx then
                    escribirSeguido(v, '> ', colorBase)
                else
                    escribirSeguido(v, '  ', colorBase);

                escribirSeguido(v, etiqueta, colorBase);
                cD := colorBase; cM := colorBase; cA := colorBase;
                if (sel = filaIdx) and (campoFecha = 1) then cD := Yellow;
                if (sel = filaIdx) and (campoFecha = 2) then cM := Yellow;
                if (sel = filaIdx) and (campoFecha = 3) then cA := Yellow;

                escribirSeguido(v, numeroConCeros(f.D, 2), cD);
                escribirSeguido(v, '/', colorBase);
                escribirSeguido(v, numeroConCeros(f.M, 2), cM);
                escribirSeguido(v, '/', colorBase);
                escribirSeguido(v, numeroConCeros(f.A, 4), cA);
            end;

        begin
            dibujarUnaFecha(1, 'Fecha Desde: ', desde);
            dibujarUnaFecha(2, 'Fecha Hasta: ', hasta);

            v.cursor.x := v.topLeft.x + 2;
            v.cursor.y := v.topLeft.y + 6;
            limpiarLineaEnVentana(v);
            if sel = 3 then
                escribirSeguido(v, '> --- CALCULAR ESTADISTICA ---', LightGreen)
            else
                escribirSeguido(v, '  --- CALCULAR ESTADISTICA ---', White);

            TextColor(White);
            GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);
        end;

        procedure editarUnaFecha(var f : tFecha);
        var
            d, m, a : Integer;
            teclaF : tecla;
        begin
            d := f.D; m := f.M; a := f.A;
            campoFecha := 1;
            repeat
                f.D := d; f.M := m; f.A := a;
                dibujarSelector;
                teclaF := leerTecla;
                case teclaF of
                    izquierda: if campoFecha > 1 then Dec(campoFecha);
                    derecha:   if campoFecha < 3 then Inc(campoFecha);
                    arriba:
                        case campoFecha of
                            1: begin Inc(d); if d > diasDelMes(m, a) then d := 1; end;
                            2: begin Inc(m); if m > 12 then m := 1; end;
                            3: if a < 2050 then Inc(a);
                        end;
                    abajo:
                        case campoFecha of
                            1: begin Dec(d); if d < 1 then d := diasDelMes(m, a); end;
                            2: begin Dec(m); if m < 1 then m := 12; end;
                            3: if a > 1980 then Dec(a);
                        end;
                end;
                if d > diasDelMes(m, a) then
                    d := diasDelMes(m, a);
            until (teclaF = enter) or (teclaF = escape);

            if teclaF = enter then
            begin
                f.D := d; f.M := m; f.A := a;
            end;
            campoFecha := 0;
        end;

    begin
        hoy := fechaActualEstadisticas;
        desde.D := 1; desde.M := 1; desde.A := hoy.A;
        hasta := hoy;
        sel := 1;
        campoFecha := 0;
        cancelado := false;
        salir := false;

        ClrScr;
        dibujarEscape(false);
        v := dibujarVentana('Rango de Fechas (Vigencia Desde)', 54, 4, 0, 0);
        if v.topLeft.x = 0 then
        begin
            cancelado := true;
            exit;
        end;

        repeat
            dibujarSelector;
            k := leerTecla;
            case k of
                arriba:
                    if sel > 1 then Dec(sel) else sel := 3;
                abajo:
                    if sel < 3 then Inc(sel) else sel := 1;
                escape:
                    begin
                        cancelado := true;
                        salir := true;
                    end;
                enter:
                    case sel of
                        1: editarUnaFecha(desde);
                        2: editarUnaFecha(hasta);
                        3:
                            if fechaAClaveEstadisticas(hasta) < fechaAClaveEstadisticas(desde) then
                            begin
                                ClrScr;
                                mostrarAviso('Rango invalido', 'Fecha hasta debe ser >= desde.');
                                ClrScr;
                                dibujarEscape(false);
                                v := dibujarVentana('Rango de Fechas (Vigencia Desde)', 54, 4, 0, 0);
                            end
                            else
                                salir := true;
                    end;
            end;
        until salir;
        ClrScr;
    end;

    procedure estadisticaCoberturaEntreFechas(var fPolizas : tArchivoPolizas);
    var
        desde, hasta : tFecha;
        cancelado : Boolean;
        conteos : tConteoCoberturas;
        totalRango : LongInt;
        cov : tipoCobertura;
        fila : LongInt;
        pct : Real;
        tabla : registroTabla;
    begin
        seleccionarRangoFechas(desde, hasta, cancelado);
        if cancelado then
            exit;

        calcularDistribucionCobertura(fPolizas, desde, hasta, conteos, totalRango);

        inicializarTabla(tabla, 4);
        cargarTitulo(tabla, 0, 'Cobertura');
        cargarTitulo(tabla, 1, 'Cantidad');
        cargarTitulo(tabla, 2, 'Porcentaje');
        cargarTitulo(tabla, 3, 'Grafico');

        fila := 0;
        cargarEnCelda(tabla, fila, 0, 'Periodo evaluado');
        cargarEnCelda(tabla, fila, 1, '-');
        cargarEnCelda(tabla, fila, 2, '-');
        cargarEnCelda(tabla, fila, 3, formatearFecha(desde) + ' al ' + formatearFecha(hasta));
        Inc(fila);

        for cov := Low(tipoCobertura) to High(tipoCobertura) do
        begin
            if totalRango > 0 then
                pct := (conteos[cov] * 100.0) / totalRango
            else
                pct := 0.0;

            cargarEnCelda(tabla, fila, 0, obtenerTextoCobertura(cov));
            cargarEnCelda(tabla, fila, 1, longIntAString(conteos[cov]));
            cargarEnCelda(tabla, fila, 2, formatearPorcentaje(pct));
            cargarEnCelda(tabla, fila, 3, barraASCII(pct, 18));
            Inc(fila);
        end;

        cargarEnCelda(tabla, fila, 0, 'TOTAL EMITIDAS');
        cargarEnCelda(tabla, fila, 1, longIntAString(totalRango));
        if totalRango > 0 then
            cargarEnCelda(tabla, fila, 2, '100.00%')
        else
            cargarEnCelda(tabla, fila, 2, '0.00%');
        cargarEnCelda(tabla, fila, 3, '');

        mostrarTabla(tabla);
        liberarTabla(tabla);
    end;

    procedure estadisticaPorcentajeAnioVehiculo(var fPolizas : tArchivoPolizas);
    var
        lista : tListaAnios;
        totalVigentes : LongInt;
        i : Integer;
        fila : LongInt;
        pct : Real;
        tabla : registroTabla;
    begin
        calcularCarteraPorAnio(fPolizas, lista, totalVigentes);
        if totalVigentes = 0 then
        begin
            ClrScr;
            mostrarAviso('Cartera por anio', 'No hay polizas vigentes registradas.');
            exit;
        end;

        inicializarTabla(tabla, 4);
        cargarTitulo(tabla, 0, 'Anio Vehiculo');
        cargarTitulo(tabla, 1, 'Polizas Vigentes');
        cargarTitulo(tabla, 2, 'Porcentaje');
        cargarTitulo(tabla, 3, 'Grafico');

        fila := 0;
        for i := 1 to lista.cant do
        begin
            pct := (lista.items[i].cantidad * 100.0) / totalVigentes;
            cargarEnCelda(tabla, fila, 0, integerToString(lista.items[i].anio));
            cargarEnCelda(tabla, fila, 1, longIntAString(lista.items[i].cantidad));
            cargarEnCelda(tabla, fila, 2, formatearPorcentaje(pct));
            cargarEnCelda(tabla, fila, 3, barraASCII(pct, 20));
            Inc(fila);
        end;

        cargarEnCelda(tabla, fila, 0, 'TOTAL VIGENTES');
        cargarEnCelda(tabla, fila, 1, longIntAString(totalVigentes));
        cargarEnCelda(tabla, fila, 2, '100.00%');
        cargarEnCelda(tabla, fila, 3, '');

        mostrarTabla(tabla);
        liberarTabla(tabla);
    end;

    procedure estadisticaEdadesClientes(var fClientes : tArchivoClientes);
    var
        rangos : tRangosEdad;
        etiquetas : array[1..5] of String[24];
        totalActivos, totalRegistrados, fila : LongInt;
        i : Integer;
        pct : Real;
        tabla : registroTabla;
    begin
        calcularDistribucionEdades(fClientes, fechaActualEstadisticas, rangos, totalActivos, totalRegistrados);
        if totalActivos = 0 then
        begin
            ClrScr;
            mostrarAviso('Edades de clientes', 'No hay clientes activos registrados.');
            exit;
        end;

        etiquetas[1] := 'Menores de 30 anios';
        etiquetas[2] := 'De 30 a 39 anios';
        etiquetas[3] := 'De 40 a 49 anios';
        etiquetas[4] := 'De 50 a 59 anios';
        etiquetas[5] := '60 anios o mas';

        inicializarTabla(tabla, 4);
        cargarTitulo(tabla, 0, 'Rango de Edad');
        cargarTitulo(tabla, 1, 'Clientes');
        cargarTitulo(tabla, 2, 'Porcentaje');
        cargarTitulo(tabla, 3, 'Grafico');

        fila := 0;
        for i := 1 to 5 do
        begin
            pct := (rangos[i] * 100.0) / totalActivos;
            cargarEnCelda(tabla, fila, 0, etiquetas[i]);
            cargarEnCelda(tabla, fila, 1, longIntAString(rangos[i]));
            cargarEnCelda(tabla, fila, 2, formatearPorcentaje(pct));
            cargarEnCelda(tabla, fila, 3, barraASCII(pct, 20));
            Inc(fila);
        end;

        cargarEnCelda(tabla, fila, 0, 'TOTAL ACTIVOS');
        cargarEnCelda(tabla, fila, 1, longIntAString(totalActivos));
        cargarEnCelda(tabla, fila, 2, '100.00%');
        cargarEnCelda(tabla, fila, 3, 'Registrados totales: ' + longIntAString(totalRegistrados));

        mostrarTabla(tabla);
        liberarTabla(tabla);
    end;

    procedure estadisticaRecaudacionYVencimientos(var fPolizas : tArchivoPolizas);
    var
        resumen : tResumenRecaudacion;
        cov : tipoCobertura;
        fila : LongInt;
        pct, promedio : Real;
        tabla : registroTabla;
    begin
        calcularRecaudacionYVencimientos(fPolizas, fechaActualEstadisticas, resumen);
        if resumen.totalVigentes = 0 then
        begin
            ClrScr;
            mostrarAviso('Recaudacion y vencimientos', 'No hay polizas activas registradas.');
            exit;
        end;

        promedio := resumen.recaudacionTotal / resumen.totalVigentes;

        inicializarTabla(tabla, 4);
        cargarTitulo(tabla, 0, 'Concepto / Cobertura');
        cargarTitulo(tabla, 1, 'Polizas Vigentes');
        cargarTitulo(tabla, 2, 'Recaudacion Mensual');
        cargarTitulo(tabla, 3, '% Ingresos');

        fila := 0;
        for cov := Low(tipoCobertura) to High(tipoCobertura) do
        begin
            if resumen.recaudacionTotal > 0.0 then
                pct := (resumen.recPorCob[cov] * 100.0) / resumen.recaudacionTotal
            else
                pct := 0.0;

            cargarEnCelda(tabla, fila, 0, obtenerTextoCobertura(cov));
            cargarEnCelda(tabla, fila, 1, longIntAString(resumen.cantPorCob[cov]));
            cargarEnCelda(tabla, fila, 2, formatearMonto(resumen.recPorCob[cov]));
            cargarEnCelda(tabla, fila, 3, formatearPorcentaje(pct));
            Inc(fila);
        end;

        cargarEnCelda(tabla, fila, 0, 'TOTAL MENSUAL');
        cargarEnCelda(tabla, fila, 1, longIntAString(resumen.totalVigentes));
        cargarEnCelda(tabla, fila, 2, formatearMonto(resumen.recaudacionTotal));
        cargarEnCelda(tabla, fila, 3, '100.00%');
        Inc(fila);

        cargarEnCelda(tabla, fila, 0, 'Cuota promedio');
        cargarEnCelda(tabla, fila, 1, '-');
        cargarEnCelda(tabla, fila, 2, formatearMonto(promedio));
        cargarEnCelda(tabla, fila, 3, '-');
        Inc(fila);

        cargarEnCelda(tabla, fila, 0, 'Vencen en 30 dias');
        cargarEnCelda(tabla, fila, 1, longIntAString(resumen.porVencer30));
        cargarEnCelda(tabla, fila, 2, 'Alerta renovacion');
        cargarEnCelda(tabla, fila, 3, '-');
        Inc(fila);

        cargarEnCelda(tabla, fila, 0, 'Vencidas activas');
        cargarEnCelda(tabla, fila, 1, longIntAString(resumen.vencidasActivas));
        cargarEnCelda(tabla, fila, 2, 'Requiere revision');
        cargarEnCelda(tabla, fila, 3, '-');
        Inc(fila);

        cargarEnCelda(tabla, fila, 0, 'Justificacion');
        cargarEnCelda(tabla, fila, 1, 'Flujo por producto');
        cargarEnCelda(tabla, fila, 2, 'Prioriza renovaciones');
        cargarEnCelda(tabla, fila, 3, 'Control de cartera');

        mostrarTabla(tabla);
        liberarTabla(tabla);
    end;

    procedure estadisticas(var fClientes : tArchivoClientes; var fPolizas : tArchivoPolizas);
    var
        menu : registroMenu;
        seleccion : Integer;
    begin
        inicializarMenu(menu);
        agregarOpcion(menu, '1. Polizas emitidas por cobertura (entre fechas)');
        agregarOpcion(menu, '2. Porcentaje de cartera por anio del vehiculo');
        agregarOpcion(menu, '3. Distribucion de cartera por edades de clientes');
        agregarOpcion(menu, '4. Recaudacion mensual estimada y vencimientos (Libre)');

        seleccion := 1;
        repeat
            ClrScr;
            menuVertical('Menu Estadisticas', menu, seleccion, 0, 0);
            case seleccion of
                1: estadisticaCoberturaEntreFechas(fPolizas);
                2: estadisticaPorcentajeAnioVehiculo(fPolizas);
                3: estadisticaEdadesClientes(fClientes);
                4: estadisticaRecaudacionYVencimientos(fPolizas);
            end;
        until seleccion = -1;
        ClrScr;
    end;

end.
