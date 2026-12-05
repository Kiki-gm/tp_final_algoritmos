unit listaTextoUnit;
{$codePage UTF-8}

interface

type
    punteroNodoTexto = ^nodoTexto;

    nodoTexto = record
        data : String;
        next : punteroNodoTexto;
    end;

    listaTexto = record
        first : punteroNodoTexto;
        last : punteroNodoTexto;
        actual : punteroNodoTexto;
        size : LongInt;
    end;

procedure inicializarListaTexto(var l : listaTexto);
function dimensionListaTexto(const l : listaTexto) : LongInt;
function listaTextoVacia(const l : listaTexto) : Boolean;
procedure agregarAListaTexto(var l : listaTexto; d : String);
function obtenerDeListaTexto(const l : listaTexto; pos : LongInt) : String;
procedure modificarDeListaTexto(var l : listaTexto; pos : LongInt; d : String);
procedure iniciarRecorridoListaTexto(var l : listaTexto);
function hayActualListaTexto(const l : listaTexto) : Boolean;
function obtenerActualListaTexto(const l : listaTexto) : String;
procedure modificarActualListaTexto(var l : listaTexto; d : String);
procedure avanzarListaTexto(var l : listaTexto);
procedure liberarListaTexto(var l : listaTexto);


implementation

    procedure inicializarListaTexto(var l : listaTexto);
    begin
        l.first := Nil;
        l.last := Nil;
        l.actual := Nil;
        l.size := 0;
    end;

    function dimensionListaTexto(const l : listaTexto) : LongInt;
    begin
        dimensionListaTexto := l.size;
    end;

    function listaTextoVacia(const l : listaTexto) : Boolean;
    begin
        listaTextoVacia := l.size = 0;
    end;

    procedure agregarAListaTexto(var l : listaTexto; d : String);
    var
        n : punteroNodoTexto;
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

    function obtenerDeListaTexto(const l : listaTexto; pos : LongInt) : String;
    var
        n : punteroNodoTexto;
        i : LongInt;
    begin
        if (pos < 1) or (pos > l.size) then
            obtenerDeListaTexto := ''
        else
        begin
            n := l.first;
            for i := 2 to pos do
                n := n^.next;
            obtenerDeListaTexto := n^.data;
        end;
    end;

    procedure modificarDeListaTexto(var l : listaTexto; pos : LongInt; d : String);
    var
        n : punteroNodoTexto;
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

    procedure iniciarRecorridoListaTexto(var l : listaTexto);
    begin
        l.actual := l.first;
    end;

    function hayActualListaTexto(const l : listaTexto) : Boolean;
    begin
        hayActualListaTexto := l.actual <> Nil;
    end;

    function obtenerActualListaTexto(const l : listaTexto) : String;
    begin
        if l.actual = Nil then
            obtenerActualListaTexto := ''
        else
            obtenerActualListaTexto := l.actual^.data;
    end;

    procedure modificarActualListaTexto(var l : listaTexto; d : String);
    begin
        if l.actual <> Nil then
            l.actual^.data := d;
    end;

    procedure avanzarListaTexto(var l : listaTexto);
    begin
        if l.actual <> Nil then
            l.actual := l.actual^.next;
    end;

    procedure liberarListaTexto(var l : listaTexto);
    var
        n : punteroNodoTexto;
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