unit listaFilasUnit;
{$codePage UTF-8}

interface

uses listaTextoUnit;

type
    punteroNodoFila = ^nodoFila;

    nodoFila = record
        celdas : listaTexto;
        next : punteroNodoFila;
    end;

    listaFilas = record
        first : punteroNodoFila;
        last : punteroNodoFila;
        actual : punteroNodoFila;
        size : LongInt;
    end;

procedure inicializarListaFilas(var l : listaFilas);
function dimensionListaFilas(const l : listaFilas) : LongInt;
procedure agregarFilaVacia(var l : listaFilas; cantidadColumnas : LongInt);
procedure agregarCeldaAFilas(var l : listaFilas; datos : String);
procedure modificarEnFilas(var l : listaFilas; fila : LongInt; columna : LongInt; datos : String);
function obtenerDeFilas(const l : listaFilas; fila : LongInt; columna : LongInt) : String;
procedure iniciarRecorridoFilas(var l : listaFilas);
procedure posicionarEnFila(var l : listaFilas; fila : LongInt);
function hayFilaActual(const l : listaFilas) : Boolean;
procedure avanzarFila(var l : listaFilas);
procedure iniciarRecorridoCeldas(var l : listaFilas);
function hayCeldaActual(const l : listaFilas) : Boolean;
function obtenerCeldaActual(const l : listaFilas) : String;
procedure avanzarCelda(var l : listaFilas);
procedure liberarListaFilas(var l : listaFilas);


implementation

    function buscarFila(const l : listaFilas; pos : LongInt) : punteroNodoFila;
    var
        n : punteroNodoFila;
        i : LongInt;
    begin
        if (pos < 1) or (pos > l.size) then
            buscarFila := Nil
        else
        begin
            n := l.first;
            for i := 2 to pos do
                n := n^.next;
            buscarFila := n;
        end;
    end;

    procedure inicializarListaFilas(var l : listaFilas);
    begin
        l.first := Nil;
        l.last := Nil;
        l.actual := Nil;
        l.size := 0;
    end;

    function dimensionListaFilas(const l : listaFilas) : LongInt;
    begin
        dimensionListaFilas := l.size;
    end;

    procedure agregarFilaVacia(var l : listaFilas; cantidadColumnas : LongInt);
    var
        n : punteroNodoFila;
        i : LongInt;
    begin
        New(n);
        inicializarListaTexto(n^.celdas);
        for i := 1 to cantidadColumnas do
            agregarAListaTexto(n^.celdas, '');
        n^.next := Nil;

        if l.first = Nil then
            l.first := n
        else
            l.last^.next := n;

        l.last := n;
        Inc(l.size);
    end;

    procedure agregarCeldaAFilas(var l : listaFilas; datos : String);
    var
        n : punteroNodoFila;
    begin
        n := l.first;
        while n <> Nil do
        begin
            agregarAListaTexto(n^.celdas, datos);
            n := n^.next;
        end;
    end;

    procedure modificarEnFilas(var l : listaFilas; fila : LongInt; columna : LongInt; datos : String);
    var
        n : punteroNodoFila;
    begin
        n := buscarFila(l, fila);
        if n <> Nil then
            modificarDeListaTexto(n^.celdas, columna, datos);
    end;

    function obtenerDeFilas(const l : listaFilas; fila : LongInt; columna : LongInt) : String;
    var
        n : punteroNodoFila;
    begin
        n := buscarFila(l, fila);
        if n = Nil then
            obtenerDeFilas := ''
        else
            obtenerDeFilas := obtenerDeListaTexto(n^.celdas, columna);
    end;

    procedure iniciarRecorridoFilas(var l : listaFilas);
    begin
        l.actual := l.first;
    end;

    procedure posicionarEnFila(var l : listaFilas; fila : LongInt);
    begin
        l.actual := buscarFila(l, fila);
    end;

    function hayFilaActual(const l : listaFilas) : Boolean;
    begin
        hayFilaActual := l.actual <> Nil;
    end;

    procedure avanzarFila(var l : listaFilas);
    begin
        if l.actual <> Nil then
            l.actual := l.actual^.next;
    end;

    procedure iniciarRecorridoCeldas(var l : listaFilas);
    begin
        if l.actual <> Nil then
            iniciarRecorridoListaTexto(l.actual^.celdas);
    end;

    function hayCeldaActual(const l : listaFilas) : Boolean;
    begin
        if l.actual = Nil then
            hayCeldaActual := false
        else
            hayCeldaActual := hayActualListaTexto(l.actual^.celdas);
    end;

    function obtenerCeldaActual(const l : listaFilas) : String;
    begin
        if l.actual = Nil then
            obtenerCeldaActual := ''
        else
            obtenerCeldaActual := obtenerActualListaTexto(l.actual^.celdas);
    end;

    procedure avanzarCelda(var l : listaFilas);
    begin
        if l.actual <> Nil then
            avanzarListaTexto(l.actual^.celdas);
    end;

    procedure liberarListaFilas(var l : listaFilas);
    var
        n : punteroNodoFila;
    begin
        while l.first <> Nil do
        begin
            n := l.first;
            l.first := n^.next;
            liberarListaTexto(n^.celdas);
            Dispose(n);
        end;
        l.last := Nil;
        l.actual := Nil;
        l.size := 0;
    end;

end.