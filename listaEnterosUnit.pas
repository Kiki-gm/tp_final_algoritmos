unit listaEnterosUnit;
{$codePage UTF-8}

interface

type
    punteroNodoEntero = ^nodoEntero;

    nodoEntero = record
        data : LongInt;
        next : punteroNodoEntero;
    end;

    listaEnteros = record
        first : punteroNodoEntero;
        last : punteroNodoEntero;
        actual : punteroNodoEntero;
        size : LongInt;
    end;

procedure inicializarListaEnteros(var l : listaEnteros);
procedure agregarAListaEnteros(var l : listaEnteros; d : LongInt);
function obtenerDeListaEnteros(const l : listaEnteros; pos : LongInt) : LongInt;
procedure modificarDeListaEnteros(var l : listaEnteros; pos : LongInt; d : LongInt);
function sumaDeListaEnteros(const l : listaEnteros) : LongInt;
function posicionDelMayor(const l : listaEnteros) : LongInt;
procedure iniciarRecorridoListaEnteros(var l : listaEnteros);
function hayActualListaEnteros(const l : listaEnteros) : Boolean;
function obtenerActualListaEnteros(const l : listaEnteros) : LongInt;
procedure modificarActualListaEnteros(var l : listaEnteros; d : LongInt);
procedure avanzarListaEnteros(var l : listaEnteros);
procedure liberarListaEnteros(var l : listaEnteros);


implementation

    procedure inicializarListaEnteros(var l : listaEnteros);
    begin
        l.first := Nil;
        l.last := Nil;
        l.actual := Nil;
        l.size := 0;
    end;

    procedure agregarAListaEnteros(var l : listaEnteros; d : LongInt);
    var
        n : punteroNodoEntero;
    begin
        New(n);
        n^.data := d;
        n^.next := Nil;

        if l.first = Nil then
            l.first := n
        else
            l.last^.next := n;

        l.last := n;
        Inc(l.size);
    end;

    function obtenerDeListaEnteros(const l : listaEnteros; pos : LongInt) : LongInt;
    var
        n : punteroNodoEntero;
        i : LongInt;
    begin
        if (pos < 1) or (pos > l.size) then
            obtenerDeListaEnteros := 0
        else
        begin
            n := l.first;
            for i := 2 to pos do
                n := n^.next;
            obtenerDeListaEnteros := n^.data;
        end;
    end;

    procedure modificarDeListaEnteros(var l : listaEnteros; pos : LongInt; d : LongInt);
    var
        n : punteroNodoEntero;
        i : LongInt;
    begin
        if (pos >= 1) and (pos <= l.size) then
        begin
            n := l.first;
            for i := 2 to pos do
                n := n^.next;
            n^.data := d;
        end;
    end;

    function sumaDeListaEnteros(const l : listaEnteros) : LongInt;
    var
        n : punteroNodoEntero;
        suma : LongInt;
    begin
        suma := 0;
        n := l.first;
        while n <> Nil do
        begin
            suma := suma + n^.data;
            n := n^.next;
        end;
        sumaDeListaEnteros := suma;
    end;

    function posicionDelMayor(const l : listaEnteros) : LongInt;
    var
        n : punteroNodoEntero;
        i, mayor : LongInt;
    begin
        mayor := 0;
        i := 0;
        n := l.first;
        while n <> Nil do
        begin
            Inc(i);
            if (mayor = 0) or (n^.data > obtenerDeListaEnteros(l, mayor)) then
                mayor := i;
            n := n^.next;
        end;
        posicionDelMayor := mayor;
    end;

    procedure iniciarRecorridoListaEnteros(var l : listaEnteros);
    begin
        l.actual := l.first;
    end;

    function hayActualListaEnteros(const l : listaEnteros) : Boolean;
    begin
        hayActualListaEnteros := l.actual <> Nil;
    end;

    function obtenerActualListaEnteros(const l : listaEnteros) : LongInt;
    begin
        if l.actual = Nil then
            obtenerActualListaEnteros := 0
        else
            obtenerActualListaEnteros := l.actual^.data;
    end;

    procedure modificarActualListaEnteros(var l : listaEnteros; d : LongInt);
    begin
        if l.actual <> Nil then
            l.actual^.data := d;
    end;

    procedure avanzarListaEnteros(var l : listaEnteros);
    begin
        if l.actual <> Nil then
            l.actual := l.actual^.next;
    end;

    procedure liberarListaEnteros(var l : listaEnteros);
    var
        n : punteroNodoEntero;
    begin
        while l.first <> Nil do
        begin
            n := l.first;
            l.first := n^.next;
            Dispose(n);
        end;
        l.last := Nil;
        l.actual := Nil;
        l.size := 0;
    end;

end.