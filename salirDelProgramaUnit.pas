unit salirDelProgramaUnit;

interface
    uses crt, archivoClientesUnit, archivoPolizasUnit, interfazDeUsuarioUnit, arbolClientesUnit, arbolPolizasUnit;

    procedure salirDelPrograma(var clientesF : tArchivoClientes; var polizasF : tArchivoPolizas; var aClientes : tArbolClientes; var aPolizas : tArbolPolizas);

implementation
    procedure salirDelPrograma(var clientesF : tArchivoClientes; var polizasF : tArchivoPolizas; var aClientes : tArbolClientes; var aPolizas : tArbolPolizas);
    var
        temp : String[3];
        i,j : Byte;
    begin
        {$i-}
        Close(clientesF);
        Close(polizasF);
        {$i+}
        liberarArbolClientes(aClientes);
        liberarArbolPolizas(aPolizas);

        ClrScr;
        for i := 1 to 3 do
        begin
            temp := '';
            for j := 1 to i do
            begin
                temp := temp + '.';
            end;
            dibujarVentana('Saliendo' + temp, 15, 0, 0, 0);
            GotoXY(dimensionesDeTerminal.x, dimensionesDeTerminal.y);
            Delay(1000);
        end;
        ClrScr;
    end;
end.