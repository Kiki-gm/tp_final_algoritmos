unit menuUnit;
{$codePage UTF-8}

interface

uses crt, salirDelProgramaUnit, gestionClientesUnit, gestionPolizasUnit, listadosUnit, estadisticasUnit, arbolClientesUnit, arbolPolizasUnit, archivoClientesUnit, archivoPolizasUnit, interfazDeUsuarioUnit; 

procedure menuPrincipal;

implementation

    procedure menuPrincipal;
    var
        menuPrincipal : registroMenu;
        seleccion : Integer;
        archivoClientes : tArchivoClientes;
        archivoPolizas : tArchivoPolizas;
        arbolCDNI, arbolCAyN : tArbolClientes;
        arbolPDNIPat : tArbolPolizas;
    begin
        inicializarArchivoClientes(archivoClientes, 'clientes.dat');
        inicializarArchivoPolizas(archivoPolizas, 'polizas.dat');
        inicializarArbolClientes(arbolCDNI);
        inicializarArbolClientes(arbolCAyN);
        inicializarArbolPolizas(arbolPDNIPat);
        
        inicializarMenu(menuPrincipal);
        agregarOpcion(menuPrincipal, 'Gestion de clientes');
        agregarOpcion(menuPrincipal, 'Gestion de polizas');
        agregarOpcion(menuPrincipal, 'Listado');
        agregarOpcion(menuPrincipal, 'Estadisticas');

        seleccion := 1;

        repeat
            ClrScr;
            seleccion := 1;
            menuVertical('Menu principal', menuPrincipal, seleccion, 0, 0);

            case seleccion of 
                -1: salirDelPrograma(archivoClientes, archivoPolizas);
                1: gestionDeClientes(archivoClientes, arbolCDNI, arbolCAyN);
                2: gestionDePolizas(archivoClientes, archivoPolizas);
                3: listados(archivoClientes, archivoPolizas, arbolCDNI, arbolCAyN, arbolPDNIPat);
                4: estadisticas(archivoClientes, archivoPolizas, arbolCDNI, arbolCAyN, arbolPDNIPat);
            end;

        until seleccion = -1;

        liberarArbolClientes(arbolCDNI);
        liberarArbolClientes(arbolCAyN);
        liberarArbolPolizas(arbolPDNIPat);
    end;
end.