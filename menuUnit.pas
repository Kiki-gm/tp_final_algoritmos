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
        arbolClientes : tArbolClientes;
        arbolPolizas : tArbolPolizas;
    begin
        inicializarArchivoClientes(archivoClientes, 'clientes.dat');
        inicializarArchivoPolizas(archivoPolizas, 'polizas.dat');
        inicializarArbolClientes(arbolClientes);
        inicializarArbolPolizas(arbolPolizas);
        
        inicializarMenu(menuPrincipal);
        agregarOpcion(menuPrincipal, 'Gestion de clientes');
        agregarOpcion(menuPrincipal, 'Gestion de polizas');
        agregarOpcion(menuPrincipal, 'Listado');
        agregarOpcion(menuPrincipal, 'Estadisticas');

        seleccion := 1;

        cursoroff;

        repeat
            ClrScr;
            seleccion := 1;
            menuVertical('Menu principal', menuPrincipal, seleccion, 0, 0);

            case seleccion of 
                -1: salirDelPrograma(archivoClientes, archivoPolizas, arbolClientes, arbolPolizas);
                1: gestionDeClientes(archivoClientes, arbolClientes);
                2: gestionDePolizas(archivoClientes, archivoPolizas, arbolClientes, arbolPolizas);
                3: listados(archivoClientes, archivoPolizas, arbolClientes, arbolPolizas);
                4: estadisticas(archivoClientes, archivoPolizas, arbolClientes, arbolPolizas);
            end;

        until seleccion = -1;
    end;
end.