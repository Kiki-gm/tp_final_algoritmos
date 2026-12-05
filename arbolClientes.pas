unit arbolClientes;

{
    Arbol AVL de clientes, ordenado por DNI. Cada nodo guarda dos datos: el cliente (copia de lo
    que hay en el archivo) y la posicion de ese cliente dentro del archivo.

    Uso:
        var arch : tArchivoClientes; arbol : tArbolClientes; pos : Integer;

        inicializarArbolClientes(arbol);
        cargarArbolClientes(arbol, arch);
        pos := buscarPosicionClientePorDNI(arbol, '12345678');      -1 si no existe
        liberarArbolClientes(arbol);

    agregarCliente(archivoClientesUnit) reordena el archivo por DNI, y eso cambia las posiciones 
    de los clientes que quedan despues del nuevo. Despues de cada alta hay que volver a llamar a
    cargarArbolClientes. Las modificaciones de un cliente existente no mueven nada, hay que usar: 
    modificarClienteEnArbol.
}

interface

uses tiposUnit, clientesUnit, archivoClientesUnit;

type
    datosArbolCliente = record
        cliente : datosCliente;
        posicion : Integer;
    end;

    tAccionArbolCliente = procedure(const data : datosArbolCliente);

    punteroNodoCliente = ^nodoArbolCliente;

    nodoArbolCliente = record
        data : datosArbolCliente;
        izq : punteroNodoCliente;
        der : punteroNodoCliente;
        altura : Integer;
    end;

    tArbolClientes = record
        raiz : punteroNodoCliente;
        size : LongInt;
    end;

procedure inicializarArbolClientes(var a : tArbolClientes);
procedure cargarArbolClientes(var a : tArbolClientes; var arch : tArchivoClientes);
procedure agregarAArbolClientes(var a : tArbolClientes; c : datosCliente; pos : Integer);
procedure modificarClienteEnArbol(var a : tArbolClientes; c : datosCliente);
function buscarPosicionClientePorDNI(const a : tArbolClientes; dni : tDNI) : Integer;
procedure obtenerClienteDeArbol(const a : tArbolClientes; dni : tDNI; var cliente : datosCliente; var encontrado : Boolean);
function dimensionArbolClientes(const a : tArbolClientes) : LongInt;
function alturaArbolClientes(const a : tArbolClientes) : Integer;
procedure recorrerArbolClientes(const a : tArbolClientes; accion : tAccionArbolCliente);
procedure liberarArbolClientes(var a : tArbolClientes);


implementation

    function alturaNodo(n : punteroNodoCliente) : Integer;
    begin
        if n = Nil then
            alturaNodo := 0
        else
            alturaNodo := n^.altura;
    end;

    procedure actualizarAltura(n : punteroNodoCliente);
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

    function factorBalance(n : punteroNodoCliente) : Integer;
    begin
        if n = Nil then
            factorBalance := 0
        else
            factorBalance := alturaNodo(n^.izq) - alturaNodo(n^.der);
    end;

    procedure rotarDerecha(var raiz : punteroNodoCliente);
    var
        nuevaRaiz : punteroNodoCliente;
    begin
        nuevaRaiz := raiz^.izq;
        raiz^.izq := nuevaRaiz^.der;
        nuevaRaiz^.der := raiz;
        actualizarAltura(raiz);
        actualizarAltura(nuevaRaiz);
        raiz := nuevaRaiz;
    end;

    procedure rotarIzquierda(var raiz : punteroNodoCliente);
    var
        nuevaRaiz : punteroNodoCliente;
    begin
        nuevaRaiz := raiz^.der;
        raiz^.der := nuevaRaiz^.izq;
        nuevaRaiz^.izq := raiz;
        actualizarAltura(raiz);
        actualizarAltura(nuevaRaiz);
        raiz := nuevaRaiz;
    end;

    procedure balancear(var raiz : punteroNodoCliente);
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

    procedure insertarNodo(var raiz : punteroNodoCliente; const dato : datosArbolCliente; var insertado : Boolean);
    var
        nuevo : punteroNodoCliente;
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
            if dato.cliente.DNI < raiz^.data.cliente.DNI then
                insertarNodo(raiz^.izq, dato, insertado)
            else if dato.cliente.DNI > raiz^.data.cliente.DNI then
                insertarNodo(raiz^.der, dato, insertado)
            else
                insertado := false;

            balancear(raiz);
        end;
    end;

    function buscarNodo(raiz : punteroNodoCliente; dni : tDNI) : punteroNodoCliente;
    var
        n : punteroNodoCliente;
        encontrado : Boolean;
    begin
        n := raiz;
        encontrado := false;

        while (n <> Nil) and (not encontrado) do
        begin
            if dni = n^.data.cliente.DNI then
                encontrado := true
            else if dni < n^.data.cliente.DNI then
                n := n^.izq
            else
                n := n^.der;
        end;

        buscarNodo := n;
    end;

    procedure recorrerNodo(n : punteroNodoCliente; accion : tAccionArbolCliente);
    begin
        if n <> Nil then
        begin
            recorrerNodo(n^.izq, accion);
            accion(n^.data);
            recorrerNodo(n^.der, accion);
        end;
    end;

    procedure liberarNodo(var n : punteroNodoCliente);
    begin
        if n <> Nil then
        begin
            liberarNodo(n^.izq);
            liberarNodo(n^.der);
            Dispose(n);
            n := Nil;
        end;
    end;

    procedure inicializarArbolClientes(var a : tArbolClientes);
    begin
        a.raiz := Nil;
        a.size := 0;
    end;

    procedure agregarAArbolClientes(var a : tArbolClientes; c : datosCliente; pos : Integer);
    var
        dato : datosArbolCliente;
        insertado : Boolean;
    begin
        dato.cliente := c;
        dato.posicion := pos;
        insertado := false;

        insertarNodo(a.raiz, dato, insertado);
        if insertado then
            Inc(a.size);
    end;

    procedure cargarArbolClientes(var a : tArbolClientes; var arch : tArchivoClientes);
    var
        i : Integer;
        cliente : datosCliente;
    begin
        liberarArbolClientes(a);

        for i := 0 to ultimaLineaArchivoClientes(arch) do
        begin
            leerArchivoClientes(arch, i, cliente);
            agregarAArbolClientes(a, cliente, i);
        end;
    end;

    procedure modificarClienteEnArbol(var a : tArbolClientes; c : datosCliente);
    var
        n : punteroNodoCliente;
    begin
        n := buscarNodo(a.raiz, c.DNI);
        if n <> Nil then
            n^.data.cliente := c;
    end;

    function buscarPosicionClientePorDNI(const a : tArbolClientes; dni : tDNI) : Integer;
    var
        n : punteroNodoCliente;
    begin
        n := buscarNodo(a.raiz, dni);
        if n = Nil then
            buscarPosicionClientePorDNI := -1
        else
            buscarPosicionClientePorDNI := n^.data.posicion;
    end;

    procedure obtenerClienteDeArbol(const a : tArbolClientes; dni : tDNI; var cliente : datosCliente; var encontrado : Boolean);
    var
        n : punteroNodoCliente;
    begin
        n := buscarNodo(a.raiz, dni);
        encontrado := n <> Nil;
        if encontrado then
            cliente := n^.data.cliente;
    end;

    function dimensionArbolClientes(const a : tArbolClientes) : LongInt;
    begin
        dimensionArbolClientes := a.size;
    end;

    function alturaArbolClientes(const a : tArbolClientes) : Integer;
    begin
        alturaArbolClientes := alturaNodo(a.raiz);
    end;

    procedure recorrerArbolClientes(const a : tArbolClientes; accion : tAccionArbolCliente);
    begin
        recorrerNodo(a.raiz, accion);
    end;

    procedure liberarArbolClientes(var a : tArbolClientes);
    begin
        liberarNodo(a.raiz);
        a.size := 0;
    end;

end.