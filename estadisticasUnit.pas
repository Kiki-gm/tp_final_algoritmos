unit estadisticasUnit;

interface
    uses archivoClientesUnit, archivoPolizasUnit, arbolClientesUnit, arbolPolizasUnit, tiposUnit, clientesUnit, polizasUnit, verificacionUnit, interfazDeUsuarioUnit;

    procedure estadisticas(var archivoClientes : tArchivoClientes; var archivoPolizas : tArchivoPolizas; var arbolCDNI : tArbolClientes; var arbolCAyN : tArbolClientes; var arbolPDNIPat : tArbolPolizas);


implementation

    procedure estadisticas(var archivoClientes : tArchivoClientes; var archivoPolizas : tArchivoPolizas; var arbolCDNI : tArbolClientes; var arbolCAyN : tArbolClientes; var arbolPDNIPat : tArbolPolizas);
    begin
      
    end;

end.