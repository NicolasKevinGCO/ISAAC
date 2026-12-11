$Computer = Get-CimInstance Win32_ComputerSystem
$BIOS = Get-CimInstance Win32_BIOS
$Windows = Get-CimInstance Win32_OperatingSystem

$OuthPath = "C:\identificacao-$env:COMPUTERNAME.txt"

$Report = @"

SYSTEM IDENTIFICATION                     

IDENTIFICAÇÃO DO COMPUTADOR                           
Nome do computador : $env:COMPUTERNAME
Usuário logado     : $env:USERNAME
Fabricante         : $($Computer.Manufacturer)
Modelo             : $($Computer.Model)
Número de série    : $($BIOS.SerialNumber)
OS         : $($Windows.Caption)
SESSION    : $(Get-Date -Format "dd/MM/yyyy HH:mm:ss")

"@

$Report | Out-File -FilePath $OuthPath -Encoding utf8

Write-Host "Arquivo gerado em: $OtputPath" -ForegroundColor Green