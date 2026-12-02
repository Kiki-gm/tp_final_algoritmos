unit tablasUnit;
{$codePage UTF-8}

{
    Unit para renderizar tablas tipo planilla en toda la consola.
    Los datos se guardan en listas enlazadas (listaTextoUnit y listaFilasUnit).

    Uso:
        var tabla : registroTabla;

        inicializarTabla(tabla, 3);
        cargarTitulo(tabla, 0, 'Nombre');
        cargarEnCelda(tabla, 0, 0, 'Juan');   fila 0, columna 0
        mostrarTabla(tabla);
        liberarTabla(tabla);

    Fila y columna empiezan en 0. Las filas se crean solas al cargar una celda.
}

interface

uses crt, interfazDeUsuarioUnit, listaTextoUnit, listaFilasUnit, listaEnterosUnit;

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
procedure mostrarTabla(const tabla : registroTabla);


implementation

const
    inicioY = 5;            { Primera fila de la caja (debajo del cartel de Escape) }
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

    { Recorta con '~' si no entra, o rellena con espacios hasta completar el ancho }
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

    { Centra el texto dentro del ancho; si no entra, lo recorta igual que ajustar }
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
            { Las filas son "infinitas": se crean las que falten hasta llegar a la pedida }
            while dimensionListaFilas(tabla.filas) <= fila do
                agregarFilaVacia(tabla.filas, tabla.columnas);

            modificarEnFilas(tabla.filas, fila + 1, columna + 1, datos);
        end;
    end;

    { Libera la memoria de todos los nodos }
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

    procedure mostrarTabla(const tabla : registroTabla);
    var
        ventana : infoVentana;
        terminal : Vector2;
        anchos : listaEnteros;
        pTexto : punteroNodoTexto;
        pFila : punteroNodoFila;
        c, mayor, suma, limite : LongInt;
        extra, sobrante, incremento : LongInt;
        pAncho : punteroNodoEntero;
        filasPorPagina, totalPaginas, pagina, i, saltear, totalFilas : LongInt;
        textoPie, sPagina, sTotal, sFilas : String;
        teclaPresionada : tecla;
        salir, redibujar, puedeAchicar : Boolean;

        { Dibuja una fila (titulos o datos) usando las funciones de interfazDeUsuarioUnit }
        procedure dibujarFila(y : LongInt; const textos : listaTexto; esTitulo : Boolean);
        var
            columna : LongInt;
            texto : String;
            color : Byte;
            pT : punteroNodoTexto;
            pA : punteroNodoEntero;
        begin
            ventana.cursor.x := 3;
            ventana.cursor.y := y;
            pT := textos.first;
            pA := anchos.first;

            for columna := 1 to tabla.columnas do
            begin
                if pT <> Nil then
                    texto := pT^.data
                else
                    texto := '';

                if esTitulo then
                    color := Yellow
                else
                    color := White;

                if esTitulo then
                    escribirSeguido(ventana, centrar(texto, pA^.data), color)
                else
                    escribirSeguido(ventana, ajustar(texto, pA^.data), color);
                if columna < tabla.columnas then
                    escribirSeguido(ventana, ' | ', Blue);

                if pT <> Nil then
                    pT := pT^.next;
                pA := pA^.next;
            end;
        end;

        procedure dibujarSeparador(y : LongInt);
        var
            columna : LongInt;
            pA : punteroNodoEntero;
        begin
            ventana.cursor.x := 3;
            ventana.cursor.y := y;
            pA := anchos.first;

            for columna := 1 to tabla.columnas do
            begin
                escribirSeguido(ventana, repetir('-', pA^.data), Blue);
                if columna < tabla.columnas then
                    escribirSeguido(ventana, '-+-', Blue);
                pA := pA^.next;
            end;
        end;

    begin
        terminal := dimensionesDeTerminal;

        { Caja que ocupa toda la consola, dejando arriba el cartel de Escape y abajo el pie }
        ventana.topLeft.x := 1;
        ventana.topLeft.y := inicioY;
        ventana.bottomRight.x := terminal.x;
        ventana.bottomRight.y := terminal.y - 1;

        { Ancho de cada columna: el texto mas largo (titulo o dato) }
        inicializarListaEnteros(anchos);

        pTexto := tabla.titulos.first;
        while pTexto <> Nil do
        begin
            if Length(pTexto^.data) < anchoMinimoColumna then
                agregarAListaEnteros(anchos, anchoMinimoColumna)
            else
                agregarAListaEnteros(anchos, Length(pTexto^.data));
            pTexto := pTexto^.next;
        end;

        pFila := tabla.filas.first;
        while pFila <> Nil do
        begin
            c := 0;
            pTexto := pFila^.celdas.first;
            while pTexto <> Nil do
            begin
                c := c + 1;
                if Length(pTexto^.data) > obtenerDeListaEnteros(anchos, c) then
                    modificarDeListaEnteros(anchos, c, Length(pTexto^.data));
                pTexto := pTexto^.next;
            end;
            pFila := pFila^.next;
        end;

        { Si no entra en pantalla, se achica la columna mas ancha de a un caracter }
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

        { Si sobra lugar, se reparte entre las columnas en proporcion a su contenido
          para que la tabla ocupe todo el ancho de la consola }
        if (suma < limite) and (suma > 0) then
        begin
            extra := limite - suma;
            sobrante := extra;

            pAncho := anchos.first;
            while pAncho <> Nil do
            begin
                incremento := (extra * pAncho^.data) div suma;
                pAncho^.data := pAncho^.data + incremento;
                sobrante := sobrante - incremento;
                pAncho := pAncho^.next;
            end;

            { El resto de la division se reparte de a un caracter por columna }
            while sobrante > 0 do
            begin
                pAncho := anchos.first;
                while (pAncho <> Nil) and (sobrante > 0) do
                begin
                    pAncho^.data := pAncho^.data + 1;
                    sobrante := sobrante - 1;
                    pAncho := pAncho^.next;
                end;
            end;
        end;

        { Paginado: filas de datos que entran entre el separador y el borde inferior }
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
            { Solo se redibuja cuando cambia la pagina; arriba/abajo no hacen nada }
            if redibujar then
            begin
                ClrScr;
                dibujarEscape(true);

                TextColor(Blue);
                dibujarCaja(ventana.topLeft, ventana.bottomRight);

                dibujarFila(inicioY + 1, tabla.titulos, true);
                dibujarSeparador(inicioY + 2);

                { Se salta hasta la primera fila de la pagina y se dibujan las que entren }
                pFila := tabla.filas.first;
                saltear := pagina * filasPorPagina;
                while (saltear > 0) and (pFila <> Nil) do
                begin
                    pFila := pFila^.next;
                    saltear := saltear - 1;
                end;

                i := 0;
                while (i < filasPorPagina) and (pFila <> Nil) do
                begin
                    dibujarFila(inicioY + 3 + i, pFila^.celdas, false);
                    pFila := pFila^.next;
                    i := i + 1;
                end;

                { Pie con la pagina actual }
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

            teclaPresionada := leerTecla;
            case teclaPresionada of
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
        until salir;

        liberarListaEnteros(anchos);
        CursorOn;
        ClrScr;
    end;

end.