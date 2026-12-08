unit tablasUnit;
{$codePage UTF-8}

{
    Unit para renderizar tablas tipo planilla en toda la consola.

    Codigo de ejemplo:

        inicializarTabla(tabla, 3);
        cargarTitulo(tabla, 0, 'Nombre');
        cargarTitulo(tabla, 1, 'Patente');
        cargarTitulo(tabla, 2, 'Poliza');
    
        agregarColumna(tabla);
        cargarTitulo(tabla, 3, 'Vencimiento');
    
        for i := 0 to 59 do
        begin
            Str(i + 1, s);
            cargarEnCelda(tabla, i, 0, 'Cliente ' + s);
            cargarEnCelda(tabla, i, 1, 'AB' + s + 'CD');
            cargarEnCelda(tabla, i, 2, 'P-' + s);
            cargarEnCelda(tabla, i, 3, '01/01/2027');
        end;
    
        mostrarTabla(tabla);
        liberarTabla(tabla);

    Fila y columna empiezan en 0. Las filas se crean solas al cargar una celda.
}

interface

uses crt, interfazDeUsuarioUnit, listaTextoUnit, listaFilasUnit, listaEnterosUnit, tiposUnit;

type
    registroTabla = record
        columnas : LongInt;
        titulos : listaTexto;
        filas : listaFilas;
    end;

procedure inicializarTabla(var tabla : registroTabla; cantidadColumnas : LongInt);
procedure agregarColumna(var tabla : registroTabla);
procedure cargarTitulo(var tabla : registroTabla; columna : LongInt; titulo : String);
procedure cargarEnCelda(var tabla : registroTabla; fila : LongInt; columna : LongInt; datos : String);
procedure liberarTabla(var tabla : registroTabla);
function cantidadFilas(const tabla : registroTabla) : LongInt;
function cantidadColumnas(const tabla : registroTabla) : LongInt;
function obtenerCelda(const tabla : registroTabla; fila : LongInt; columna : LongInt) : String;
procedure mostrarTabla(var tabla : registroTabla);
procedure mostrarTablaConEncabezado(var tabla : registroTabla; dni : tDNI; AyN : tApellidoYNombres);


implementation

const
    inicioY = 5;
    anchoMinimoColumna = 3;

    function repetir(caracter : Char; cantidad : LongInt) : String;
    var
        resultado : String;
        i : LongInt;
    begin
        resultado := '';
        for i := 1 to cantidad do
            resultado := resultado + caracter;
        repetir := resultado;
    end;

    function ajustar(texto : String; ancho : LongInt) : String;
    var
        resultado : String;
    begin
        if Length(texto) > ancho then
        begin
            if ancho > 1 then
                resultado := Copy(texto, 1, ancho - 1) + '~'
            else
                resultado := Copy(texto, 1, ancho);
        end
        else
            resultado := texto + repetir(' ', ancho - Length(texto));
        ajustar := resultado;
    end;

    function centrar(texto : String; ancho : LongInt) : String;
    var
        izquierda : LongInt;
    begin
        if Length(texto) >= ancho then
            centrar := ajustar(texto, ancho)
        else
        begin
            izquierda := (ancho - Length(texto)) div 2;
            centrar := repetir(' ', izquierda) + texto + repetir(' ', ancho - Length(texto) - izquierda);
        end;
    end;

    function tituloPorDefecto(columna : LongInt) : String;
    var
        numero : String;
    begin
        Str(columna + 1, numero);
        tituloPorDefecto := 'Columna ' + numero;
    end;

    procedure inicializarTabla(var tabla : registroTabla; cantidadColumnas : LongInt);
    var
        i : LongInt;
    begin
        if cantidadColumnas < 1 then
            cantidadColumnas := 1;

        tabla.columnas := cantidadColumnas;
        inicializarListaTexto(tabla.titulos);
        inicializarListaFilas(tabla.filas);

        for i := 0 to cantidadColumnas - 1 do
            agregarAListaTexto(tabla.titulos, tituloPorDefecto(i));
    end;

    procedure agregarColumna(var tabla : registroTabla);
    begin
        tabla.columnas := tabla.columnas + 1;
        agregarAListaTexto(tabla.titulos, tituloPorDefecto(tabla.columnas - 1));
        agregarCeldaAFilas(tabla.filas, '');
    end;

    procedure cargarTitulo(var tabla : registroTabla; columna : LongInt; titulo : String);
    begin
        if (columna >= 0) and (columna < tabla.columnas) then
            modificarDeListaTexto(tabla.titulos, columna + 1, titulo);
    end;

    procedure cargarEnCelda(var tabla : registroTabla; fila : LongInt; columna : LongInt; datos : String);
    begin
        if (fila >= 0) and (columna >= 0) and (columna < tabla.columnas) then
        begin
            while dimensionListaFilas(tabla.filas) <= fila do
                agregarFilaVacia(tabla.filas, tabla.columnas);

            modificarEnFilas(tabla.filas, fila + 1, columna + 1, datos);
        end;
    end;

    procedure liberarTabla(var tabla : registroTabla);
    begin
        liberarListaTexto(tabla.titulos);
        liberarListaFilas(tabla.filas);
        tabla.columnas := 0;
    end;

    function cantidadFilas(const tabla : registroTabla) : LongInt;
    begin
        cantidadFilas := dimensionListaFilas(tabla.filas);
    end;

    function cantidadColumnas(const tabla : registroTabla) : LongInt;
    begin
        cantidadColumnas := tabla.columnas;
    end;

    function obtenerCelda(const tabla : registroTabla; fila : LongInt; columna : LongInt) : String;
    begin
        obtenerCelda := obtenerDeFilas(tabla.filas, fila + 1, columna + 1);
    end;

    procedure mostrarTabla(var tabla : registroTabla);
    var
        ventana : infoVentana;
        terminal : Vector2;
        anchos : listaEnteros;
        mayor, suma, limite : LongInt;
        extra, sobrante, incremento : LongInt;
        filasPorPagina, totalPaginas, pagina, i, totalFilas : LongInt;
        textoPie, sPagina, sTotal, sFilas : String;
        salir, redibujar, puedeAchicar : Boolean;

        procedure dibujarCelda(texto : String; ancho : LongInt; esTitulo : Boolean; esUltima : Boolean);
        begin
            if esTitulo then
                escribirSeguido(ventana, centrar(texto, ancho), Yellow)
            else
                escribirSeguido(ventana, ajustar(texto, ancho), White);

            if not esUltima then
                escribirSeguido(ventana, ' | ', Blue);
        end;

        procedure dibujarTitulos(y : LongInt);
        var
            columna : LongInt;
        begin
            ventana.cursor.x := 3;
            ventana.cursor.y := y;
            iniciarRecorridoListaTexto(tabla.titulos);
            iniciarRecorridoListaEnteros(anchos);

            for columna := 1 to tabla.columnas do
            begin
                dibujarCelda(obtenerActualListaTexto(tabla.titulos), obtenerActualListaEnteros(anchos),
                             true, columna = tabla.columnas);
                avanzarListaTexto(tabla.titulos);
                avanzarListaEnteros(anchos);
            end;
        end;

        procedure dibujarFilaActual(y : LongInt);
        var
            columna : LongInt;
        begin
            ventana.cursor.x := 3;
            ventana.cursor.y := y;
            iniciarRecorridoCeldas(tabla.filas);
            iniciarRecorridoListaEnteros(anchos);

            for columna := 1 to tabla.columnas do
            begin
                dibujarCelda(obtenerCeldaActual(tabla.filas), obtenerActualListaEnteros(anchos),
                             false, columna = tabla.columnas);
                avanzarCelda(tabla.filas);
                avanzarListaEnteros(anchos);
            end;
        end;

        procedure dibujarSeparador(y : LongInt);
        var
            columna : LongInt;
        begin
            ventana.cursor.x := 3;
            ventana.cursor.y := y;
            iniciarRecorridoListaEnteros(anchos);

            for columna := 1 to tabla.columnas do
            begin
                escribirSeguido(ventana, repetir('-', obtenerActualListaEnteros(anchos)), Blue);
                if columna < tabla.columnas then
                    escribirSeguido(ventana, '-+-', Blue);
                avanzarListaEnteros(anchos);
            end;
        end;

        procedure procesarTecla(t : tecla);
        begin
            case t of
                izquierda:
                begin
                    if pagina > 0 then
                        pagina := pagina - 1
                    else
                        pagina := totalPaginas - 1;
                    redibujar := true;
                end;
                derecha:
                begin
                    if pagina < totalPaginas - 1 then
                        pagina := pagina + 1
                    else
                        pagina := 0;
                    redibujar := true;
                end;
                escape:
                    salir := true;
            end;
        end;

    begin
        terminal := dimensionesDeTerminal;

        ventana.topLeft.x := 1;
        ventana.topLeft.y := inicioY;
        ventana.bottomRight.x := terminal.x;
        ventana.bottomRight.y := terminal.y - 1;

        inicializarListaEnteros(anchos);

        iniciarRecorridoListaTexto(tabla.titulos);
        while hayActualListaTexto(tabla.titulos) do
        begin
            if Length(obtenerActualListaTexto(tabla.titulos)) < anchoMinimoColumna then
                agregarAListaEnteros(anchos, anchoMinimoColumna)
            else
                agregarAListaEnteros(anchos, Length(obtenerActualListaTexto(tabla.titulos)));
            avanzarListaTexto(tabla.titulos);
        end;

        iniciarRecorridoFilas(tabla.filas);
        while hayFilaActual(tabla.filas) do
        begin
            iniciarRecorridoCeldas(tabla.filas);
            iniciarRecorridoListaEnteros(anchos);
            while hayCeldaActual(tabla.filas) do
            begin
                if Length(obtenerCeldaActual(tabla.filas)) > obtenerActualListaEnteros(anchos) then
                    modificarActualListaEnteros(anchos, Length(obtenerCeldaActual(tabla.filas)));
                avanzarCelda(tabla.filas);
                avanzarListaEnteros(anchos);
            end;
            avanzarFila(tabla.filas);
        end;

        suma := sumaDeListaEnteros(anchos);
        limite := (LongInt(terminal.x) - 4) - (3 * (tabla.columnas - 1));
        puedeAchicar := true;
        while (suma > limite) and puedeAchicar do
        begin
            mayor := posicionDelMayor(anchos);
            if obtenerDeListaEnteros(anchos, mayor) <= anchoMinimoColumna then
                puedeAchicar := false
            else
            begin
                modificarDeListaEnteros(anchos, mayor, obtenerDeListaEnteros(anchos, mayor) - 1);
                suma := suma - 1;
            end;
        end;

        if (suma < limite) and (suma > 0) then
        begin
            extra := limite - suma;
            sobrante := extra;

            iniciarRecorridoListaEnteros(anchos);
            while hayActualListaEnteros(anchos) do
            begin
                incremento := (extra * obtenerActualListaEnteros(anchos)) div suma;
                modificarActualListaEnteros(anchos, obtenerActualListaEnteros(anchos) + incremento);
                sobrante := sobrante - incremento;
                avanzarListaEnteros(anchos);
            end;

            while sobrante > 0 do
            begin
                iniciarRecorridoListaEnteros(anchos);
                while hayActualListaEnteros(anchos) and (sobrante > 0) do
                begin
                    modificarActualListaEnteros(anchos, obtenerActualListaEnteros(anchos) + 1);
                    sobrante := sobrante - 1;
                    avanzarListaEnteros(anchos);
                end;
            end;
        end;

        totalFilas := dimensionListaFilas(tabla.filas);
        filasPorPagina := LongInt(terminal.y) - 9;
        if filasPorPagina < 1 then
            filasPorPagina := 1;
        totalPaginas := (totalFilas + filasPorPagina - 1) div filasPorPagina;
        if totalPaginas < 1 then
            totalPaginas := 1;

        pagina := 0;
        salir := false;
        redibujar := true;
        CursorOff;

        repeat
            if redibujar then
            begin
                ClrScr;
                dibujarEscape(true);

                TextColor(Blue);
                dibujarCaja(ventana.topLeft, ventana.bottomRight);

                dibujarTitulos(inicioY + 1);
                dibujarSeparador(inicioY + 2);

                posicionarEnFila(tabla.filas, (pagina * filasPorPagina) + 1);
                i := 0;
                while (i < filasPorPagina) and hayFilaActual(tabla.filas) do
                begin
                    dibujarFilaActual(inicioY + 3 + i);
                    avanzarFila(tabla.filas);
                    i := i + 1;
                end;

                Str(pagina + 1, sPagina);
                Str(totalPaginas, sTotal);
                Str(totalFilas, sFilas);
                textoPie := 'Pagina ' + sPagina + '/' + sTotal + '  |  <- -> Cambiar pagina  |  Filas: ' + sFilas;
                if Length(textoPie) > LongInt(terminal.x) - 1 then
                    textoPie := Copy(textoPie, 1, LongInt(terminal.x) - 1);
                ventana.cursor.x := 1;
                ventana.cursor.y := terminal.y;
                escribirSeguido(ventana, textoPie, LightBlue);
                TextColor(White);

                redibujar := false;
            end;

            procesarTecla(leerTecla);

            while KeyPressed and (not salir) do
                procesarTecla(leerTecla);
        until salir;

        liberarListaEnteros(anchos);
        CursorOn;
        ClrScr;
    end;

    procedure mostrarTablaConEncabezado(var tabla : registroTabla; dni : tDNI; AyN : tApellidoYNombres);
    var
        ventana : infoVentana;
        terminal : Vector2;
        anchos : listaEnteros;
        mayor, suma, limite : LongInt;
        extra, sobrante, incremento : LongInt;
        filasPorPagina, totalPaginas, pagina, i, totalFilas : LongInt;
        textoPie, sPagina, sTotal, sFilas : String;
        salir, redibujar, puedeAchicar : Boolean;

        procedure dibujarCelda(texto : String; ancho : LongInt; esTitulo : Boolean; esUltima : Boolean);
        begin
            if esTitulo then
                escribirSeguido(ventana, centrar(texto, ancho), Yellow)
            else
                escribirSeguido(ventana, ajustar(texto, ancho), White);

            if not esUltima then
                escribirSeguido(ventana, ' | ', Blue);
        end;

        procedure dibujarTitulos(y : LongInt);
        var
            columna : LongInt;
        begin
            ventana.cursor.x := 3;
            ventana.cursor.y := y;
            iniciarRecorridoListaTexto(tabla.titulos);
            iniciarRecorridoListaEnteros(anchos);

            for columna := 1 to tabla.columnas do
            begin
                dibujarCelda(obtenerActualListaTexto(tabla.titulos), obtenerActualListaEnteros(anchos),
                             true, columna = tabla.columnas);
                avanzarListaTexto(tabla.titulos);
                avanzarListaEnteros(anchos);
            end;
        end;

        procedure dibujarFilaActual(y : LongInt);
        var
            columna : LongInt;
        begin
            ventana.cursor.x := 3;
            ventana.cursor.y := y;
            iniciarRecorridoCeldas(tabla.filas);
            iniciarRecorridoListaEnteros(anchos);

            for columna := 1 to tabla.columnas do
            begin
                dibujarCelda(obtenerCeldaActual(tabla.filas), obtenerActualListaEnteros(anchos),
                             false, columna = tabla.columnas);
                avanzarCelda(tabla.filas);
                avanzarListaEnteros(anchos);
            end;
        end;

        procedure dibujarSeparador(y : LongInt);
        var
            columna : LongInt;
        begin
            ventana.cursor.x := 3;
            ventana.cursor.y := y;
            iniciarRecorridoListaEnteros(anchos);

            for columna := 1 to tabla.columnas do
            begin
                escribirSeguido(ventana, repetir('-', obtenerActualListaEnteros(anchos)), Blue);
                if columna < tabla.columnas then
                    escribirSeguido(ventana, '-+-', Blue);
                avanzarListaEnteros(anchos);
            end;
        end;

        procedure procesarTecla(t : tecla);
        begin
            case t of
                izquierda:
                begin
                    if pagina > 0 then
                        pagina := pagina - 1
                    else
                        pagina := totalPaginas - 1;
                    redibujar := true;
                end;
                derecha:
                begin
                    if pagina < totalPaginas - 1 then
                        pagina := pagina + 1
                    else
                        pagina := 0;
                    redibujar := true;
                end;
                escape:
                    salir := true;
            end;
        end;

    begin
        terminal := dimensionesDeTerminal;

        ventana.topLeft.x := 1;
        ventana.topLeft.y := inicioY;
        ventana.bottomRight.x := terminal.x;
        ventana.bottomRight.y := terminal.y - 1;

        inicializarListaEnteros(anchos);

        iniciarRecorridoListaTexto(tabla.titulos);
        while hayActualListaTexto(tabla.titulos) do
        begin
            if Length(obtenerActualListaTexto(tabla.titulos)) < anchoMinimoColumna then
                agregarAListaEnteros(anchos, anchoMinimoColumna)
            else
                agregarAListaEnteros(anchos, Length(obtenerActualListaTexto(tabla.titulos)));
            avanzarListaTexto(tabla.titulos);
        end;

        iniciarRecorridoFilas(tabla.filas);
        while hayFilaActual(tabla.filas) do
        begin
            iniciarRecorridoCeldas(tabla.filas);
            iniciarRecorridoListaEnteros(anchos);
            while hayCeldaActual(tabla.filas) do
            begin
                if Length(obtenerCeldaActual(tabla.filas)) > obtenerActualListaEnteros(anchos) then
                    modificarActualListaEnteros(anchos, Length(obtenerCeldaActual(tabla.filas)));
                avanzarCelda(tabla.filas);
                avanzarListaEnteros(anchos);
            end;
            avanzarFila(tabla.filas);
        end;

        suma := sumaDeListaEnteros(anchos);
        limite := (LongInt(terminal.x) - 4) - (3 * (tabla.columnas - 1));
        puedeAchicar := true;
        while (suma > limite) and puedeAchicar do
        begin
            mayor := posicionDelMayor(anchos);
            if obtenerDeListaEnteros(anchos, mayor) <= anchoMinimoColumna then
                puedeAchicar := false
            else
            begin
                modificarDeListaEnteros(anchos, mayor, obtenerDeListaEnteros(anchos, mayor) - 1);
                suma := suma - 1;
            end;
        end;

        if (suma < limite) and (suma > 0) then
        begin
            extra := limite - suma;
            sobrante := extra;

            iniciarRecorridoListaEnteros(anchos);
            while hayActualListaEnteros(anchos) do
            begin
                incremento := (extra * obtenerActualListaEnteros(anchos)) div suma;
                modificarActualListaEnteros(anchos, obtenerActualListaEnteros(anchos) + incremento);
                sobrante := sobrante - incremento;
                avanzarListaEnteros(anchos);
            end;

            while sobrante > 0 do
            begin
                iniciarRecorridoListaEnteros(anchos);
                while hayActualListaEnteros(anchos) and (sobrante > 0) do
                begin
                    modificarActualListaEnteros(anchos, obtenerActualListaEnteros(anchos) + 1);
                    sobrante := sobrante - 1;
                    avanzarListaEnteros(anchos);
                end;
            end;
        end;

        totalFilas := dimensionListaFilas(tabla.filas);
        filasPorPagina := LongInt(terminal.y) - 9;
        if filasPorPagina < 1 then
            filasPorPagina := 1;
        totalPaginas := (totalFilas + filasPorPagina - 1) div filasPorPagina;
        if totalPaginas < 1 then
            totalPaginas := 1;

        pagina := 0;
        salir := false;
        redibujar := true;
        CursorOff;

        repeat
            if redibujar then
            begin
                ClrScr;
                dibujarEscape(true);
                dibujarEncabezadoDNIAyN(dni, AyN, 15);

                TextColor(Blue);
                dibujarCaja(ventana.topLeft, ventana.bottomRight);

                dibujarTitulos(inicioY + 1);
                dibujarSeparador(inicioY + 2);

                posicionarEnFila(tabla.filas, (pagina * filasPorPagina) + 1);
                i := 0;
                while (i < filasPorPagina) and hayFilaActual(tabla.filas) do
                begin
                    dibujarFilaActual(inicioY + 3 + i);
                    avanzarFila(tabla.filas);
                    i := i + 1;
                end;

                Str(pagina + 1, sPagina);
                Str(totalPaginas, sTotal);
                Str(totalFilas, sFilas);
                textoPie := 'Pagina ' + sPagina + '/' + sTotal + '  |  <- -> Cambiar pagina  |  Filas: ' + sFilas;
                if Length(textoPie) > LongInt(terminal.x) - 1 then
                    textoPie := Copy(textoPie, 1, LongInt(terminal.x) - 1);
                ventana.cursor.x := 1;
                ventana.cursor.y := terminal.y;
                escribirSeguido(ventana, textoPie, LightBlue);
                TextColor(White);

                redibujar := false;
            end;

            procesarTecla(leerTecla);

            while KeyPressed and (not salir) do
                procesarTecla(leerTecla);
        until salir;

        liberarListaEnteros(anchos);
        CursorOn;
        ClrScr;
    end;

end.