unit listadosUnit;

interface
    uses archivoPolizasUnit, archivoClientesUnit, clientesUnit, polizasUnit, arbolClientesUnit, arbolPolizasUnit, tiposUnit, tablasUnit;

    procedure listados(var archivoDeClientes : tArchivoClientes; var archivoDePolizas : tArchivoPolizas; var arbolClientesDNI : tArbolClientes; var arbolClientesAyN : tArbolClientes; var arbolPolizas : tArbolPolizas);


implementation

    procedure listados(var archivoDeClientes : tArchivoClientes; var archivoDePolizas : tArchivoPolizas; var arbolClientesDNI : tArbolClientes; var arbolClientesAyN : tArbolClientes; var arbolPolizas : tArbolPolizas);
       
        procedure listadoClientesOrdAyN(var archivoDeClientes : tArchivoClientes; var archivoDePolizas : tArchivoPolizas; var arbolClientesDNI : tArbolClientes);
        const
            cantColumnas = 5;
        var
            regT : registroTabla;
            i : integer;
            cliente : datosCliente;
        begin
            i := 0;
            cargarArbolClientesOrdAyN(arbolClientesDNI, archivoDeClientes); //Probablemente acoplamiento. Considerar remover después.
            inicializarTabla(regT, cantColumnas);
            cargarTitulo(regT, 0, 'Apellido y Nombre');
            cargarTitulo(regT, 1,'DNI');
            cargarTitulo(regT, 2,'Dirección');
            cargarTitulo(regT, 3,'Teléfono');
            cargarTitulo(regT, 4,'E-Mail');

            iniciarRecorridoArbolClientes(arbolClientesDNI);
            while hayActualArbolClientes(arbolClientesDNI) do
            begin
                cliente := obtenerClienteActualArbolClientes(arbolClientesDNI);
                cargarEnCelda(regT, i, 0, cliente.apellidoYNombres);
                cargarEnCelda(regT, i, 1, cliente.DNI);
                cargarEnCelda(regT, i, 2, cliente.direccion);
                cargarEnCelda(regT, i, 3, cliente.celular);
                cargarEnCelda(regT, i, 4, cliente.email);
                Inc(i);
                avanzarArbolClientes(arbolClientesDNI);
            end;

            mostrarTabla(regT);
            liberarTabla(regT);
        end;
   
    begin
        listadoClientesOrdAyN(archivoDeClientes, archivoDePolizas, arbolClientesDNI);
    end;

end.