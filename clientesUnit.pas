unit clientesUnit;

interface
uses tiposUnit;

type
    datosCliente = record
        DNI : tDNI;
        apellidoYNombres : tApellidoYNombres;
        direccion : tDireccion;
        fechaDeNacimiento : tFecha; //Nótese que la fecha se ha cambiado de un String[8] a un record. Considerar revertir el cambio de ser conveniente.
        celular : tCelular;
        email : tEmail;    
        estado : tEstado;
        cantPol : tCantPol;
    end;

{Se añaden acá por ahora, para evitar un choque de dependencias entre tiposUnit,clientesUnit y verificationUnit}
function aplicarMayus(nombre : String):String; 
function DispParaAlta(var cliente : datosCliente):Boolean;

implementation

{Si algún campo está vacío, el registro del cliente no está disponible para el alta. 
Falta añadir compatibilidad con tFecha para el primer condicional.}
function DispParaAlta(var cliente : datosCliente):Boolean;
begin
    if (cliente.ApellidoYNombres = '') or (cliente.direccion = '') or (cliente.email = '') then  
    begin
        DispParaAlta := False;  
    end
    else
        DispParaAlta := true;
end;

{Aplica mayusculas a la primer letra, y a cualquier subcadena de dos o más caractéres, 
precedida por un espacio blanco. Esto le permite funcionar con nombres como "Lin Wu", "D'artagnan", o "Jean-Pierre"}
function aplicarMayus(nombre : String):String;
    var
    i : Cardinal;
    temp : String;
    begin
        temp := nombre;

        if (ord(nombre[1]) >= 97) and (ord(nombre[1]) <= 119) then
            temp[1] := upcase(nombre[1]);

        for i := 2 to length(temp) do
        begin

            //Se modifican todas las mayúsculas, para evitar casos como 'fRAnCisCo PEralTA' siendo aceptados tal y como están.
            if (ord(nombre[i]) >= 65) and (ord(nombre[i]) <= 90) then 
                temp[i] := LowerCase(nombre[i]);

            //Se aplican mayúsculas de nuevo, según ciertas reglas
            if (ord(temp[i]) >= 97) and (ord(temp[i]) <= 119) and (i <= length(nombre) - 1) then 
            begin
                if (ord(nombre[i-1]) = 32) or (ord(nombre[i-1]) = 45) and (ord(nombre[i+1]) <> 32) then
                    temp[i] := upcase(nombre[i]);  
            end;
        end;
        aplicarMayus := temp;
    end;

end.