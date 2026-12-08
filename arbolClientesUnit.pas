unit arbolClientesUnit;

{
    Arbol AVL de clientes, ordenado por DNI. Cada nodo guarda dos datos: el cliente (copia de lo
    que hay en el archivo) y la posicion de ese cliente dentro del archivo.

    Uso:
        var arch : tArchivoClientes; arbol : tArbolClientes; pos : Integer;

        inicializarArbolClientes(arbol);
        cargarArbolClientesOrdDNI(arbol, arch);
        pos := buscarPosicionClientePorDNI(arbol, '12345678');      -1 si no existe
        liberarArbolClientes(arbol);

    Recorrido en orden (sirve para el arbol por DNI y para el de apellido y nombre), sin punteros desde afuera:
        iniciarRecorridoArbolClientes(arbol);
        while hayActualArbolClientes(arbol) do
        begin
            cliente := obtenerClienteActualArbolClientes(arbol);
            pos := obtenerPosicionActualArbolClientes(arbol);
            avanzarArbolClientes(arbol);
        end;

    agregarCliente(archivoClientesUnit) reordena el archivo por DNI, y eso cambia las posiciones 
    de los clientes que quedan despues del nuevo. Despues de cada alta hay que volver a llamar a
    cargarArbolClientesOrdDNI. Las modificaciones de un cliente existente no mueven nada, hay que usar: 
    modificarClienteEnArbolOrdDNI.
}

interface

uses tiposUnit, clientesUnit, archivoClientesUnit;

const
    maxPilaArbolClientes = 64;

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

    tOrdenArbolClientes = (sinOrden, ordenDNI, ordenAyN);

    tArbolClientes = record
        orden : tOrdenArbolClientes;
        raiz : punteroNodoCliente;
        size : LongInt;
        pila : array[1..maxPilaArbolClientes] of punteroNodoCliente;
        tope : Integer;
    end;

procedure inicializarArbolClientes(var a : tArbolClientes);
procedure cargarArbolClientesOrdDNI(var a : tArbolClientes; var arch : tArchivoClientes);
procedure asegurarArbolClientesOrdDNI(var a : tArbolClientes; var arch : tArchivoClientes);
procedure agregarAArbolClientesOrdDNI(var a : tArbolClientes; c : datosCliente; pos : Integer);
procedure modificarClienteEnArbolOrdDNI(var a : tArbolClientes; c : datosCliente);
function buscarPosicionClientePorDNI(const a : tArbolClientes; dni : tDNI) : Integer;
procedure obtenerClienteDeArbolOrdDNI(const a : tArbolClientes; dni : tDNI; var cliente : datosCliente; var encontrado : Boolean);
function dimensionArbolClientes(const a : tArbolClientes) : LongInt;
function alturaArbolClientes(const a : tArbolClientes) : Integer;
procedure recorrerArbolClientes(const a : tArbolClientes; accion : tAccionArbolCliente);
procedure liberarArbolClientes(var a : tArbolClientes);
procedure iniciarRecorridoArbolClientes(var a : tArbolClientes);
function hayActualArbolClientes(const a : tArbolClientes) : Boolean;
function obtenerClienteActualArbolClientes(const a : tArbolClientes) : datosCliente;
function obtenerPosicionActualArbolClientes(const a : tArbolClientes) : Integer;
procedure avanzarArbolClientes(var a : tArbolClientes);

//Subprogramas para Arbol ordenado por Apellido y Nombre del punto 1 de la sección listados
procedure agregarAArbolClientesOrdAyN(var a : tArbolClientes; c : datosCliente; pos : Integer);
procedure cargarArbolClientesOrdAyN(var a : tArbolClientes; var arch : tArchivoClientes);
procedure modificarClienteEnArbolOrdAyN(var a : tArbolClientes; c : datosCliente);
function buscarPosicionClientePorAyN(const a : tArbolClientes; AyN : tApellidoYNombres) : Integer;
procedure obtenerClienteDeArbolOrdAyN(const a : tArbolClientes; AyN : tApellidoYNombres; var cliente : datosCliente; var encontrado : Boolean);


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

    procedure insertarNodoOrdDNI(var raiz : punteroNodoCliente; const dato : datosArbolCliente; var insertado : Boolean);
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
                insertarNodoOrdDNI(raiz^.izq, dato, insertado)
            else if dato.cliente.DNI > raiz^.data.cliente.DNI then
                insertarNodoOrdDNI(raiz^.der, dato, insertado)
            else
                insertado := false;

            balancear(raiz);
        end;
    end;

    function buscarNodoOrdDNI(raiz : punteroNodoCliente; dni : tDNI) : punteroNodoCliente;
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

        buscarNodoOrdDNI := n;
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
        a.tope := 0;
        a.orden := sinOrden;
    end;

    procedure agregarAArbolClientesOrdDNI(var a : tArbolClientes; c : datosCliente; pos : Integer);
    var
        dato : datosArbolCliente;
        insertado : Boolean;
    begin
        dato.cliente := c;
        dato.posicion := pos;
        insertado := false;

        insertarNodoOrdDNI(a.raiz, dato, insertado);
        if insertado then
            Inc(a.size);
    end;

    procedure cargarArbolClientesOrdDNI(var a : tArbolClientes; var arch : tArchivoClientes);
    var
        i : Integer;
        cliente : datosCliente;
    begin
        liberarArbolClientes(a);

        for i := 0 to ultimaLineaArchivoClientes(arch) do
        begin
            leerArchivoClientes(arch, i, cliente);
            agregarAArbolClientesOrdDNI(a, cliente, i);
        end;

        a.orden := ordenDNI;
    end;

    procedure asegurarArbolClientesOrdDNI(var a : tArbolClientes; var arch : tArchivoClientes);
    begin
        if (a.orden <> ordenDNI) or (a.size <> FileSize(arch)) then
            cargarArbolClientesOrdDNI(a, arch);
    end;

    procedure modificarClienteEnArbolOrdDNI(var a : tArbolClientes; c : datosCliente);
    var
        n : punteroNodoCliente;
    begin
        n := buscarNodoOrdDNI(a.raiz, c.DNI);
        if n <> Nil then
            n^.data.cliente := c;
    end;

    function buscarPosicionClientePorDNI(const a : tArbolClientes; dni : tDNI) : Integer;
    var
        n : punteroNodoCliente;
    begin
        n := buscarNodoOrdDNI(a.raiz, dni);
        if n = Nil then
            buscarPosicionClientePorDNI := -1
        else
            buscarPosicionClientePorDNI := n^.data.posicion;
    end;

    procedure obtenerClienteDeArbolOrdDNI(const a : tArbolClientes; dni : tDNI; var cliente : datosCliente; var encontrado : Boolean);
    var
        n : punteroNodoCliente;
    begin
        n := buscarNodoOrdDNI(a.raiz, dni);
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
        a.tope := 0;
        a.orden := sinOrden;
    end;

    procedure iniciarRecorridoArbolClientes(var a : tArbolClientes);
    var
        n : punteroNodoCliente;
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

    function hayActualArbolClientes(const a : tArbolClientes) : Boolean;
    begin
        hayActualArbolClientes := a.tope > 0;
    end;

    function obtenerClienteActualArbolClientes(const a : tArbolClientes) : datosCliente;
    var
        vacio : datosCliente;
    begin
        if a.tope > 0 then
            obtenerClienteActualArbolClientes := a.pila[a.tope]^.data.cliente
        else
        begin
            inicializarCliente(vacio, '');
            obtenerClienteActualArbolClientes := vacio;
        end;
    end;

    function obtenerPosicionActualArbolClientes(const a : tArbolClientes) : Integer;
    begin
        if a.tope > 0 then
            obtenerPosicionActualArbolClientes := a.pila[a.tope]^.data.posicion
        else
            obtenerPosicionActualArbolClientes := -1;
    end;

    procedure avanzarArbolClientes(var a : tArbolClientes);
    var
        n : punteroNodoCliente;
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

    
    
    procedure insertarNodoOrdAyN(var raiz : punteroNodoCliente; const dato : datosArbolCliente; var insertado : Boolean);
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
            if dato.cliente.apellidoYNombres < raiz^.data.cliente.apellidoYNombres then
                insertarNodoOrdAyN(raiz^.izq, dato, insertado)
            else if dato.cliente.apellidoYNombres > raiz^.data.cliente.apellidoYNombres then
                insertarNodoOrdAyN(raiz^.der, dato, insertado)
            else
                insertado := false;

            balancear(raiz);
        end;
    end;

    function buscarNodoOrdAyN(raiz : punteroNodoCliente; AyN : tApellidoYNombres) : punteroNodoCliente;
    var
        n : punteroNodoCliente;
        encontrado : Boolean;
    begin
        n := raiz;
        encontrado := false;

        while (n <> Nil) and (not encontrado) do
        begin
            if AyN = n^.data.cliente.apellidoYNombres then
                encontrado := true
            else if AyN < n^.data.cliente.apellidoYNombres then
                n := n^.izq
            else
                n := n^.der;
        end;

        buscarNodoOrdAyN := n;
    end;

    procedure agregarAArbolClientesOrdAyN(var a : tArbolClientes; c : datosCliente; pos : Integer);
    var
        dato : datosArbolCliente;
        insertado : Boolean;
    begin
        dato.cliente := c;
        dato.posicion := pos;
        insertado := false;

        insertarNodoOrdAyN(a.raiz, dato, insertado);
        if insertado then
            Inc(a.size);
    end;

    procedure cargarArbolClientesOrdAyN(var a : tArbolClientes; var arch : tArchivoClientes);
    var
        i : Integer;
        cliente : datosCliente;
    begin
        liberarArbolClientes(a);

        for i := 0 to ultimaLineaArchivoClientes(arch) do
        begin
            leerArchivoClientes(arch, i, cliente);
            agregarAArbolClientesOrdAyN(a, cliente, i);
        end;

        a.orden := ordenAyN;
    end;

    procedure modificarClienteEnArbolOrdAyN(var a : tArbolClientes; c : datosCliente);
    var
        n : punteroNodoCliente;
    begin
        n := buscarNodoOrdAyN(a.raiz, c.apellidoYNombres);
        if n <> Nil then
            n^.data.cliente := c;
    end;

    function buscarPosicionClientePorAyN(const a : tArbolClientes; AyN : tApellidoYNombres) : Integer;
    var
        n : punteroNodoCliente;
    begin
        n := buscarNodoOrdAyN(a.raiz, AyN);
        if n = Nil then
            buscarPosicionClientePorAyN := -1
        else
            buscarPosicionClientePorAyN := n^.data.posicion;
    end;

    procedure obtenerClienteDeArbolOrdAyN(const a : tArbolClientes; AyN : tApellidoYNombres; var cliente : datosCliente; var encontrado : Boolean);
    var
        n : punteroNodoCliente;
    begin
        n := buscarNodoOrdAyN(a.raiz, AyN);
        encontrado := n <> Nil;
        if encontrado then
            cliente := n^.data.cliente;
    end;

end.