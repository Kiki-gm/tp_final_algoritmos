unit arbolPolizasUnit;

{
    Arbol AVL de polizas, ordenado por DNI y, a igual DNI, por patente (la misma clave que usa
    buscarIndicePoliza). Cada nodo guarda dos datos: la poliza (copia de lo que hay en el archivo)
    y la posicion de esa poliza dentro del archivo.

    Uso:
        var arch : tArchivoPolizas; arbol : tArbolPolizas; pos : Integer;

        inicializarArbolPolizas(arbol);
        cargarArbolPolizas(arbol, arch);
        pos := buscarPosicionPoliza(arbol, '12345678', 'AB123CD');      -1 si no existe
        liberarArbolPolizas(arbol);

    Las polizas siempre se agregan al final del archivo, asi que despues de agregarPoliza alcanza con:
        agregarAArbolPolizas(arbol, poliza, ultimaLineaArchivoPolizas(arch));
    Las modificaciones de una poliza existente no mueven nada, hay que usar: modificarPolizaEnArbol.
}

interface

uses tiposUnit, polizasUnit, archivoPolizasUnit, verificacionUnit;

const
    maxPilaArbolPolizas = 64;

type
    datosArbolPoliza = record
        poliza : datosPoliza;
        posicion : Integer;
    end;

    punteroNodoPoliza = ^nodoArbolPoliza;

    nodoArbolPoliza = record
        data : datosArbolPoliza;
        izq : punteroNodoPoliza;
        der : punteroNodoPoliza;
        altura : Integer;
    end;

    tOrdenArbolPolizas = (sinOrden, ordenDNIyPat, ordenFVyPat, ordenPatente);

    tArbolPolizas = record
        orden : tOrdenArbolPolizas;
        raiz : punteroNodoPoliza;
        size : LongInt;
        pila : array[1..maxPilaArbolPolizas] of punteroNodoPoliza;
        tope : Integer;
    end;

procedure inicializarArbolPolizas(var a : tArbolPolizas);
procedure cargarArbolPolizas(var a : tArbolPolizas; var arch : tArchivoPolizas);
procedure asegurarArbolPolizas(var a : tArbolPolizas; var arch : tArchivoPolizas);
procedure agregarAArbolPolizas(var a : tArbolPolizas; p : datosPoliza; pos : Integer);
procedure modificarPolizaEnArbol(var a : tArbolPolizas; p : datosPoliza);
function buscarPosicionPoliza(const a : tArbolPolizas; dni : tDNI; patente : tPatente) : Integer;
procedure obtenerPolizaDeArbol(const a : tArbolPolizas; dni : tDNI; patente : tPatente; var poliza : datosPoliza; var encontrado : Boolean);
function dimensionArbolPolizas(const a : tArbolPolizas) : LongInt;
function alturaArbolPolizas(const a : tArbolPolizas) : Integer;
procedure liberarArbolPolizas(var a : tArbolPolizas);

procedure iniciarRecorridoArbolPolizas(var a : tArbolPolizas);
function hayActualArbolPolizas(const a : tArbolPolizas) : Boolean;
function obtenerPolizaActualArbolPolizas(const a : tArbolPolizas) : datosPoliza;
function obtenerPosicionActualArbolPolizas(const a : tArbolPolizas) : Integer;
procedure avanzarArbolPolizas(var a : tArbolPolizas);

//Subprogramas para Arbol ordenado por Apellido y Nombre del punto 1 de la sección listados
procedure agregarAArbolPolizasOrdFV(var aPolizas : tArbolPolizas; poliza : datosPoliza; pos : Integer);
procedure cargarAArbolPolizasOrdFV(var aPolizas : tArbolPolizas; var arch : tArchivoPolizas);
procedure modificarAArbolPolizasOrdFV(var aPolizas : tArbolPolizas; poliza : datosPoliza);
function buscarPosicionArbolPolizasOrdFV(const aPolizas : tArbolPolizas; numero : tNumeroPoliza) : Integer;
procedure obtenerPolizaArbolPolizasOrdFV(const aPolizas : tArbolPolizas; numero : tNumeroPoliza; var poliza : datosPoliza; var encontrado : Boolean);

// Subprogramas para Arbol ordenado por Patente
procedure agregarAArbolPolizasOrdPatente(var aPolizas : tArbolPolizas; poliza : datosPoliza; pos : Integer);
procedure cargarAArbolPolizasOrdPatente(var aPolizas : tArbolPolizas; var arch : tArchivoPolizas);
procedure modificarAArbolPolizasOrdPatente(var aPolizas : tArbolPolizas; poliza : datosPoliza);
function buscarPosicionArbolPolizasOrdPatente(const aPolizas : tArbolPolizas; patente : tPatente) : Integer;
procedure obtenerPolizaArbolPolizasOrdPatente(const aPolizas : tArbolPolizas; patente : tPatente; var poliza : datosPoliza; var encontrado : Boolean);

implementation

    function compararClave(dni1 : tDNI; patente1 : tPatente; dni2 : tDNI; patente2 : tPatente) : Integer;
    begin
        if dni1 < dni2 then
            compararClave := -1
        else if dni1 > dni2 then
            compararClave := 1
        else if patente1 < patente2 then
            compararClave := -1
        else if patente1 > patente2 then
            compararClave := 1
        else
            compararClave := 0;
    end;

    function alturaNodo(n : punteroNodoPoliza) : Integer;
    begin
        if n = Nil then
            alturaNodo := 0
        else
            alturaNodo := n^.altura;
    end;

    procedure actualizarAltura(n : punteroNodoPoliza);
    var
        hi, hd : Integer;
    begin
        hi := alturaNodo(n^.izq);
        hd := alturaNodo(n^.der);
        if hi > hd then
            n^.altura := hi + 1
        else
            n^.altura := hd + 1;
    end;

    function factorBalance(n : punteroNodoPoliza) : Integer;
    begin
        if n = Nil then
            factorBalance := 0
        else
            factorBalance := alturaNodo(n^.izq) - alturaNodo(n^.der);
    end;

    procedure rotarDerecha(var raiz : punteroNodoPoliza);
    var
        nuevaRaiz : punteroNodoPoliza;
    begin
        nuevaRaiz := raiz^.izq;
        raiz^.izq := nuevaRaiz^.der;
        nuevaRaiz^.der := raiz;
        actualizarAltura(raiz);
        actualizarAltura(nuevaRaiz);
        raiz := nuevaRaiz;
    end;

    procedure rotarIzquierda(var raiz : punteroNodoPoliza);
    var
        nuevaRaiz : punteroNodoPoliza;
    begin
        nuevaRaiz := raiz^.der;
        raiz^.der := nuevaRaiz^.izq;
        nuevaRaiz^.izq := raiz;
        actualizarAltura(raiz);
        actualizarAltura(nuevaRaiz);
        raiz := nuevaRaiz;
    end;

    procedure balancear(var raiz : punteroNodoPoliza);
    var
        fb : Integer;
    begin
        actualizarAltura(raiz);
        fb := factorBalance(raiz);

        if fb > 1 then
        begin
            if factorBalance(raiz^.izq) < 0 then
                rotarIzquierda(raiz^.izq);
            rotarDerecha(raiz);
        end
        else if fb < -1 then
        begin
            if factorBalance(raiz^.der) > 0 then
                rotarDerecha(raiz^.der);
            rotarIzquierda(raiz);
        end;
    end;

    procedure insertarNodo(var raiz : punteroNodoPoliza; const dato : datosArbolPoliza; var insertado : Boolean);
    var
        nuevo : punteroNodoPoliza;
        c : Integer;
    begin
        if raiz = Nil then
        begin
            New(nuevo);
            nuevo^.data := dato;
            nuevo^.izq := Nil;
            nuevo^.der := Nil;
            nuevo^.altura := 1;
            raiz := nuevo;
            insertado := true;
        end
        else
        begin
            c := compararClave(dato.poliza.DNI, dato.poliza.patente,
                               raiz^.data.poliza.DNI, raiz^.data.poliza.patente);

            if c < 0 then
                insertarNodo(raiz^.izq, dato, insertado)
            else if c > 0 then
                insertarNodo(raiz^.der, dato, insertado)
            else
                insertado := false;

            balancear(raiz);
        end;
    end;

    function buscarNodo(raiz : punteroNodoPoliza; dni : tDNI; patente : tPatente) : punteroNodoPoliza;
    var
        n : punteroNodoPoliza;
        c : Integer;
        encontrado : Boolean;
    begin
        n := raiz;
        encontrado := false;

        while (n <> Nil) and (not encontrado) do
        begin
            c := compararClave(dni, patente, n^.data.poliza.DNI, n^.data.poliza.patente);

            if c = 0 then
                encontrado := true
            else if c < 0 then
                n := n^.izq
            else
                n := n^.der;
        end;

        buscarNodo := n;
    end;

    procedure liberarNodo(var n : punteroNodoPoliza);
    begin
        if n <> Nil then
        begin
            liberarNodo(n^.izq);
            liberarNodo(n^.der);
            Dispose(n);
            n := Nil;
        end;
    end;

    procedure inicializarArbolPolizas(var a : tArbolPolizas);
    begin
        a.raiz := Nil;
        a.size := 0;
        a.tope := 0;
        a.orden := sinOrden;
    end;

    procedure agregarAArbolPolizas(var a : tArbolPolizas; p : datosPoliza; pos : Integer);
    var
        dato : datosArbolPoliza;
        insertado : Boolean;
    begin
        dato.poliza := p;
        dato.posicion := pos;
        insertado := false;

        insertarNodo(a.raiz, dato, insertado);
        if insertado then
            Inc(a.size);
    end;

    procedure cargarArbolPolizas(var a : tArbolPolizas; var arch : tArchivoPolizas);
    var
        i : Integer;
        poliza : datosPoliza;
    begin
        liberarArbolPolizas(a);

        for i := 0 to ultimaLineaArchivoPolizas(arch) do
        begin
            leerArchivoPolizas(arch, i, poliza);
            agregarAArbolPolizas(a, poliza, i);
        end;

        a.orden := ordenDNIyPat;
    end;

    procedure asegurarArbolPolizas(var a : tArbolPolizas; var arch : tArchivoPolizas);
    begin
        if (a.orden <> ordenDNIyPat) and (a.size <> FileSize(arch)) then
            cargarArbolPolizas(a, arch);
    end;

    procedure modificarPolizaEnArbol(var a : tArbolPolizas; p : datosPoliza);
    var
        n : punteroNodoPoliza;
    begin
        n := buscarNodo(a.raiz, p.DNI, p.patente);
        if n <> Nil then
            n^.data.poliza := p;
    end;

    function buscarPosicionPoliza(const a : tArbolPolizas; dni : tDNI; patente : tPatente) : Integer;
    var
        n : punteroNodoPoliza;
    begin
        n := buscarNodo(a.raiz, dni, patente);
        if n = Nil then
            buscarPosicionPoliza := -1
        else
            buscarPosicionPoliza := n^.data.posicion;
    end;

    procedure obtenerPolizaDeArbol(const a : tArbolPolizas; dni : tDNI; patente : tPatente; var poliza : datosPoliza; var encontrado : Boolean);
    var
        n : punteroNodoPoliza;
    begin
        n := buscarNodo(a.raiz, dni, patente);
        encontrado := n <> Nil;
        if encontrado then
            poliza := n^.data.poliza;
    end;

    function dimensionArbolPolizas(const a : tArbolPolizas) : LongInt;
    begin
        dimensionArbolPolizas := a.size;
    end;

    function alturaArbolPolizas(const a : tArbolPolizas) : Integer;
    begin
        alturaArbolPolizas := alturaNodo(a.raiz);
    end;

    procedure liberarArbolPolizas(var a : tArbolPolizas);
    begin
        liberarNodo(a.raiz);
        a.size := 0;
        a.tope := 0;
    end;

    procedure iniciarRecorridoArbolPolizas(var a : tArbolPolizas);
    var
        n : punteroNodoPoliza;
    begin
        a.tope := 0;
        n := a.raiz;

        while n <> Nil do
        begin
            Inc(a.tope);
            a.pila[a.tope] := n;
            n := n^.izq;
        end;
    end;

    function hayActualArbolPolizas(const a : tArbolPolizas) : Boolean;
    begin
        hayActualArbolPolizas := a.tope > 0;
    end;

    function obtenerPolizaActualArbolPolizas(const a : tArbolPolizas) : datosPoliza;
    var
        vacio : datosPoliza;
    begin
        if a.tope > 0 then
            obtenerPolizaActualArbolPolizas := a.pila[a.tope]^.data.poliza
        else
        begin
            inicializarPoliza(vacio);
            obtenerPolizaActualArbolPolizas := vacio;
        end;
    end;

    function obtenerPosicionActualArbolPolizas(const a : tArbolPolizas) : Integer;
    begin
        if a.tope > 0 then
            obtenerPosicionActualArbolPolizas := a.pila[a.tope]^.data.posicion
        else
            obtenerPosicionActualArbolPolizas := -1;
    end;

    procedure avanzarArbolPolizas(var a : tArbolPolizas);
    var
        n : punteroNodoPoliza;
    begin
        if a.tope > 0 then
        begin
            n := a.pila[a.tope]^.der;
            Dec(a.tope);

            while n <> Nil do
            begin
                Inc(a.tope);
                a.pila[a.tope] := n;
                n := n^.izq;
            end;
        end;
    end;

    function compararPatente( patente1 : tPatente; patente2 : tPatente) : Integer;
    begin
        if patente1 < patente2 then
            compararPatente := -1
        else if patente1 > patente2 then
            compararPatente := 1
        else
            compararPatente := 0;
    end;
    
    procedure insertarNodoOrdFV(var raiz : punteroNodoPoliza; const dato : datosArbolPoliza; var insertado : Boolean);
    var
        nuevo : punteroNodoPoliza;
        c : Integer;
    begin
        if raiz = Nil then
        begin
            New(nuevo);
            nuevo^.data := dato;
            nuevo^.izq := Nil;
            nuevo^.der := Nil;
            nuevo^.altura := 1;
            raiz := nuevo;
            insertado := true;
        end
        else
        begin
            if fechaEsMenor(dato.poliza.fecha.vigenciaDesde, raiz^.data.poliza.fecha.vigenciaDesde) then
                insertarNodoOrdFV(raiz^.izq, dato, insertado)
            else if fechaEsMenor(raiz^.data.poliza.fecha.vigenciaDesde, dato.poliza.fecha.vigenciaDesde) then
                insertarNodoOrdFV(raiz^.der, dato, insertado)
            else
            begin
                c := compararPatente(dato.poliza.patente, raiz^.data.poliza.patente);
                if (c = 0) and (dato.poliza.numPol < raiz^.data.poliza.numPol) then
                    c := -1
                else if (c = 0) and (dato.poliza.numPol > raiz^.data.poliza.numPol) then
                    c := 1;

                if c < 0 then
                    insertarNodoOrdFV(raiz^.izq, dato, insertado)
                else if c > 0 then
                    insertarNodoOrdFV(raiz^.der, dato, insertado)
                else
                    insertado := false;
            end;

            balancear(raiz);
        end;
    end;

    function buscarNodoOrdFV(raiz : punteroNodoPoliza; numeroDePoliza : tNumeroPoliza) : punteroNodoPoliza;
    var
        n : punteroNodoPoliza;
        encontrado : Boolean;
    begin
        n := raiz;
        encontrado := false;

        while (n <> Nil) and (not encontrado) do
        begin
            if numeroDePoliza = n^.data.poliza.numPol then
                encontrado := true
            else if numeroDePoliza < n^.data.poliza.numPol then
                n := n^.izq
            else
                n := n^.der;
        end;

        buscarNodoOrdFV := n;
    end;

    procedure agregarAArbolPolizasOrdFV(var aPolizas : tArbolPolizas; poliza : datosPoliza; pos : Integer);
    var
        dato : datosArbolPoliza;
        insertado : Boolean;
    begin
        dato.poliza := poliza;
        dato.posicion := pos;
        insertado := false;

        insertarNodoOrdFV(aPolizas.raiz, dato, insertado);
        if insertado then
            Inc(aPolizas.size);
    end;

    procedure cargarAArbolPolizasOrdFV(var aPolizas : tArbolPolizas; var arch : tArchivoPolizas);
    var
        i : Integer;
        poliza : datosPoliza;
    begin
        liberarArbolPolizas(aPolizas);

        for i := 0 to ultimaLineaArchivoPolizas(arch) do
        begin
            leerArchivoPolizas(arch, i, poliza);
            agregarAArbolPolizasOrdFV(aPolizas, poliza, i);
        end;

        aPolizas.orden := ordenFVyPat;
    end;
    
    procedure modificarAArbolPolizasOrdFV(var aPolizas : tArbolPolizas; poliza : datosPoliza);
    var
        n : punteroNodoPoliza;
    begin
        n := buscarNodoOrdFV(aPolizas.raiz, poliza.numPol);
        if n <> Nil then
            n^.data.poliza := poliza;
    end;

    function buscarPosicionArbolPolizasOrdFV(const aPolizas : tArbolPolizas; numero : tNumeroPoliza) : Integer;
    var
        n : punteroNodoPoliza;
    begin
        n := buscarNodoOrdFV(aPolizas.raiz, numero);
        if n = Nil then
            buscarPosicionArbolPolizasOrdFV := -1
        else
            buscarPosicionArbolPolizasOrdFV := n^.data.posicion;
    end;

    procedure obtenerPolizaArbolPolizasOrdFV(const aPolizas : tArbolPolizas; numero : tNumeroPoliza; var poliza : datosPoliza; var encontrado : Boolean);
    var
        n : punteroNodoPoliza;
    begin
        n := buscarNodoOrdFV(aPolizas.raiz, numero);
        encontrado := n <> Nil;
        if encontrado then
            poliza := n^.data.poliza;
    end;

    procedure insertarNodoOrdPatente(var raiz : punteroNodoPoliza; const dato : datosArbolPoliza; var insertado : Boolean);
    var
        nuevo : punteroNodoPoliza;
        c : Integer;
    begin
        if raiz = Nil then
        begin
            New(nuevo);
            nuevo^.data := dato;
            nuevo^.izq := Nil;
            nuevo^.der := Nil;
            nuevo^.altura := 1;
            raiz := nuevo;
            insertado := true;
        end
        else
        begin
            c := compararPatente(dato.poliza.patente, raiz^.data.poliza.patente);
            if (c = 0) and (dato.poliza.numPol < raiz^.data.poliza.numPol) then
                c := -1
            else if (c = 0) and (dato.poliza.numPol > raiz^.data.poliza.numPol) then
                c := 1;

            if c < 0 then
                insertarNodoOrdPatente(raiz^.izq, dato, insertado)
            else if c > 0 then
                insertarNodoOrdPatente(raiz^.der, dato, insertado)
            else
                insertado := false;

            balancear(raiz);
        end;
    end;

    function buscarNodoOrdPatente(raiz : punteroNodoPoliza; patente : tPatente) : punteroNodoPoliza;
    var
        n : punteroNodoPoliza;
        c : Integer;
        encontrado : Boolean;
    begin
        n := raiz;
        encontrado := false;

        while (n <> Nil) and (not encontrado) do
        begin
            c := compararPatente(patente, n^.data.poliza.patente);

            if c = 0 then
                encontrado := true
            else if c < 0 then
                n := n^.izq
            else
                n := n^.der;
        end;

        buscarNodoOrdPatente := n;
    end;

    procedure agregarAArbolPolizasOrdPatente(var aPolizas : tArbolPolizas; poliza : datosPoliza; pos : Integer);
    var
        dato : datosArbolPoliza;
        insertado : Boolean;
    begin
        dato.poliza := poliza;
        dato.posicion := pos;
        insertado := false;

        insertarNodoOrdPatente(aPolizas.raiz, dato, insertado);
        if insertado then
            Inc(aPolizas.size);
    end;

    procedure cargarAArbolPolizasOrdPatente(var aPolizas : tArbolPolizas; var arch : tArchivoPolizas);
    var
        i : Integer;
        poliza : datosPoliza;
    begin
        liberarArbolPolizas(aPolizas);

        for i := 0 to ultimaLineaArchivoPolizas(arch) do
        begin
            leerArchivoPolizas(arch, i, poliza);
            agregarAArbolPolizasOrdPatente(aPolizas, poliza, i);
        end;

        aPolizas.orden := ordenPatente;
    end;

    procedure modificarAArbolPolizasOrdPatente(var aPolizas : tArbolPolizas; poliza : datosPoliza);
    var
        n : punteroNodoPoliza;
    begin
        n := buscarNodoOrdPatente(aPolizas.raiz, poliza.patente);
        if n <> Nil then
            n^.data.poliza := poliza;
    end;

    function buscarPosicionArbolPolizasOrdPatente(const aPolizas : tArbolPolizas; patente : tPatente) : Integer;
    var
        n : punteroNodoPoliza;
    begin
        n := buscarNodoOrdPatente(aPolizas.raiz, patente);
        if n = Nil then
            buscarPosicionArbolPolizasOrdPatente := -1
        else
            buscarPosicionArbolPolizasOrdPatente := n^.data.posicion;
    end;

    procedure obtenerPolizaArbolPolizasOrdPatente(const aPolizas : tArbolPolizas; patente : tPatente; var poliza : datosPoliza; var encontrado : Boolean);
    var
        n : punteroNodoPoliza;
    begin
        n := buscarNodoOrdPatente(aPolizas.raiz, patente);
        encontrado := n <> Nil;
        if encontrado then
            poliza := n^.data.poliza;
    end;

end.