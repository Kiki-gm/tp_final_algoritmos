unit listaEstadisticasUnit;

interface
    type
        tDatoEst = record
            clave    : LongInt;
            etiqueta : String[32];
            cantidad : LongInt;
            monto    : Real;
        end;

        tPuntEst = ^tNodoEst;

        tNodoEst = record
            info : tDatoEst;
            sig  : tPuntEst;
        end;

        tListaEst = record
            cab, act : tPuntEst;
            tam      : Word;
        end;

    procedure crearListaEstadisticas(var l : tListaEst);
    function listaEstadisticasLlena(l : tListaEst) : Boolean;
    procedure agregarOrdenadoListaEstadisticas(var l : tListaEst; x : tDatoEst);
    procedure primeroListaEstadisticas(var l : tListaEst);
    procedure siguienteListaEstadisticas(var l : tListaEst);
    function finListaEstadisticas(l : tListaEst) : Boolean;
    procedure recuperarListaEstadisticas(l : tListaEst; var x : tDatoEst);
    procedure modificarListaEstadisticas(var l : tListaEst; x : tDatoEst);
    procedure buscarListaEstadisticas(var l : tListaEst; clave : LongInt; var enc : Boolean);
    function dimensionListaEstadisticas(l : tListaEst) : Word;
    procedure liberarListaEstadisticas(var l : tListaEst);



implementation

    procedure crearListaEstadisticas(var l : tListaEst);
    begin
        l.cab := nil;
        l.act := nil;
        l.tam := 0;
    end;

    function listaEstadisticasLlena(l : tListaEst) : Boolean;
    begin
        listaEstadisticasLlena := (l.tam = High(Word)) or (GetHeapStatus.TotalFree < SizeOf(tNodoEst));
    end;

    procedure agregarOrdenadoListaEstadisticas(var l : tListaEst; x : tDatoEst);
    var
        dir, ant, cur : tPuntEst;
    begin
        if not listaEstadisticasLlena(l) then
        begin
            New(dir);
            dir^.info := x;
            if (l.cab = nil) or (l.cab^.info.clave > x.clave) then
            begin
                dir^.sig := l.cab;
                l.cab := dir;
            end
            else
            begin
                ant := l.cab;
                cur := l.cab^.sig;
                while (cur <> nil) and (cur^.info.clave < x.clave) do
                begin
                    ant := cur;
                    cur := cur^.sig;
                end;
                dir^.sig := cur;
                ant^.sig := dir;
            end;
            Inc(l.tam);
        end;
    end;

    procedure primeroListaEstadisticas(var l : tListaEst);
    begin
        l.act := l.cab;
    end;

    procedure siguienteListaEstadisticas(var l : tListaEst);
    begin
        if l.act <> nil then
            l.act := l.act^.sig;
    end;

    function finListaEstadisticas(l : tListaEst) : Boolean;
    begin
        finListaEstadisticas := l.act = nil;
    end;

    procedure recuperarListaEstadisticas(l : tListaEst; var x : tDatoEst);
    begin
        if l.act <> nil then
            x := l.act^.info;
    end;

    procedure modificarListaEstadisticas(var l : tListaEst; x : tDatoEst);
    begin
        if l.act <> nil then
            l.act^.info := x;
    end;

    procedure buscarListaEstadisticas(var l : tListaEst; clave : LongInt; var enc : Boolean);
    var
        dato : tDatoEst;
        seguir : Boolean;
    begin
        enc := false;
        seguir := true;
        primeroListaEstadisticas(l);
        while (not finListaEstadisticas(l)) and (not enc) and seguir do
        begin
            recuperarListaEstadisticas(l, dato);
            if dato.clave = clave then
                enc := true
            else if dato.clave > clave then
                seguir := false
            else
                siguienteListaEstadisticas(l);
        end;
    end;

    function dimensionListaEstadisticas(l : tListaEst) : Word;
    begin
        dimensionListaEstadisticas := l.tam;
    end;

    procedure liberarListaEstadisticas(var l : tListaEst);
    var
        dir : tPuntEst;
    begin
        while l.cab <> nil do
        begin
            dir := l.cab;
            l.cab := l.cab^.sig;
            Dispose(dir);
        end;
        l.act := nil;
        l.tam := 0;
    end;

end.