# ============================================================
# ISAAC // INTELLIGENT SYSTEM ANALYSIS
#         & AUTOMATED CONTROL
# PowerShell 5.1+
# ============================================================

Clear-Host

$ErrorActionPreference = "SilentlyContinue"

# ============================================================
# CONFIGURACAO
# ============================================================

$DiagnosisName = "ISAAC // INTELLIGENT SYSTEM ANALYSIS
         & AUTOMATED CONTROL"
$DiagnosisVersion = "3.0.0"

$InicioDiagnostico = Get-Date

$Resultados = @()

# ============================================================
# INTERFACE
# ============================================================

function Mostrar-Banner {

    Write-Host @"
  ██╗███████╗ █████╗  █████╗  ██████╗
  ██║██╔════╝██╔══██╗██╔══██╗██╔════╝
  ██║███████╗███████║███████║██║     
  ██║╚════██║██╔══██║██╔══██║██║     
  ██║███████║██║  ██║██║  ██║╚██████╗
  ╚═╝╚══════╝╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝

       INTELLIGENT SYSTEM ANALYSIS
          & AUTOMATED CONTROL

                 v3.0.0
"@ -ForegroundColor Cyan
}

function Mostrar-Cabecalho {

    param(
        [string]$Titulo
    )

    Write-Host ""
    Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor DarkCyan
    Write-Host "║ " -ForegroundColor DarkCyan -NoNewline
    Write-Host ("// {0,-55}" -f $Titulo) -ForegroundColor Cyan -NoNewline
    Write-Host "║" -ForegroundColor DarkCyan
    Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor DarkCyan
}

function Mostrar-Status {

    param(
        [string]$Status,
        [string]$Mensagem
    )

    switch ($Status) {

        "OK" {

            Write-Host "  [ " -ForegroundColor DarkCyan -NoNewline
            Write-Host "ONLINE" -ForegroundColor Green -NoNewline
            Write-Host " ] " -ForegroundColor DarkCyan -NoNewline
            Write-Host $Mensagem -ForegroundColor Gray
        }

        "ATENCAO" {

            Write-Host "  [ " -ForegroundColor DarkCyan -NoNewline
            Write-Host "WARN" -ForegroundColor Yellow -NoNewline
            Write-Host "   ] " -ForegroundColor DarkCyan -NoNewline
            Write-Host $Mensagem -ForegroundColor Yellow
        }

        "CRITICO" {

            Write-Host "  [ " -ForegroundColor DarkCyan -NoNewline
            Write-Host "CRIT" -ForegroundColor Red -NoNewline
            Write-Host "   ] " -ForegroundColor DarkCyan -NoNewline
            Write-Host $Mensagem -ForegroundColor Red
        }

        default {

            Write-Host "  [ " -ForegroundColor DarkCyan -NoNewline
            Write-Host "INFO" -ForegroundColor Magenta -NoNewline
            Write-Host "   ] " -ForegroundColor DarkCyan -NoNewline
            Write-Host $Mensagem -ForegroundColor Cyan
        }
    }
}

function Mostrar-Identidade {

    param(
        $Computador,
        $Windows
    )

    Write-Host ""
    Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor DarkMagenta
    Write-Host "║                 SYSTEM IDENTIFICATION                     ║" -ForegroundColor Magenta
    Write-Host "╠════════════════════════════════════════════════════════════╣" -ForegroundColor DarkMagenta

    Write-Host "║ " -ForegroundColor DarkMagenta -NoNewline
    Write-Host ("HOST       : {0,-43}" -f $env:COMPUTERNAME) -ForegroundColor Gray -NoNewline
    Write-Host "║" -ForegroundColor DarkMagenta

    Write-Host "║ " -ForegroundColor DarkMagenta -NoNewline
    Write-Host ("USER       : {0,-43}" -f $env:USERNAME) -ForegroundColor Gray -NoNewline
    Write-Host "║" -ForegroundColor DarkMagenta

    Write-Host "║ " -ForegroundColor DarkMagenta -NoNewline
    Write-Host ("OS         : {0,-43}" -f $Windows.Caption) -ForegroundColor Gray -NoNewline
    Write-Host "║" -ForegroundColor DarkMagenta

    Write-Host "║ " -ForegroundColor DarkMagenta -NoNewline
    Write-Host ("SESSION    : {0,-43}" -f (Get-Date -Format "dd/MM/yyyy HH:mm:ss")) -ForegroundColor Gray -NoNewline
    Write-Host "║" -ForegroundColor DarkMagenta

    Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor DarkMagenta
    Write-Host ""
}

# ============================================================
# FUNCOES DE RESULTADO
# ============================================================

function Adicionar-Resultado {

    param(
        [string]$Categoria,
        [string]$Status,
        [string]$Mensagem,
        [int]$Pontuacao
    )

    $script:Resultados += [PSCustomObject]@{
        Categoria = $Categoria
        Status    = $Status
        Mensagem  = $Mensagem
        Pontuacao = $Pontuacao
    }
}

function Formatar-GB {

    param(
        [double]$Bytes
    )

    return [math]::Round(
        $Bytes / 1GB,
        2
    )
}

# ============================================================
# INICIO
# ============================================================

Mostrar-Banner

# ============================================================
# COLETA BASE
# ============================================================

try {

    $computador = Get-CimInstance Win32_ComputerSystem

    $windows = Get-CimInstance Win32_OperatingSystem

    $cpu = Get-CimInstance Win32_Processor |
        Select-Object -First 1

    $bios = Get-CimInstance Win32_BIOS |
        Select-Object -First 1

    $placaMae = Get-CimInstance Win32_BaseBoard |
        Select-Object -First 1

}
catch {

    Write-Host "Erro ao coletar informacoes basicas." -ForegroundColor Red
}

Mostrar-Identidade $computador $windows

# ============================================================
# IDENTIFICACAO DO COMPUTADOR
# ============================================================

Mostrar-Cabecalho "IDENTIFICACAO DO COMPUTADOR"

try {

    Write-Host "Nome do computador : $env:COMPUTERNAME"
    Write-Host "Usuario logado     : $env:USERNAME"
    Write-Host "Fabricante         : $($computador.Manufacturer)"
    Write-Host "Modelo             : $($computador.Model)"
    Write-Host "Numero de serie    : $($bios.SerialNumber)"

}
catch {

    Write-Host "Nao foi possivel obter todas as informacoes." -ForegroundColor Red
}

# ============================================================
# PROCESSADOR
# ============================================================

Mostrar-Cabecalho "PROCESSADOR"

try {

    Write-Host "Modelo             : $($cpu.Name)"
    Write-Host "Nucleos fisicos    : $($cpu.NumberOfCores)"
    Write-Host "Threads            : $($cpu.NumberOfLogicalProcessors)"
    Write-Host "Clock atual        : $($cpu.CurrentClockSpeed) MHz"
    Write-Host "Clock maximo       : $($cpu.MaxClockSpeed) MHz"

}
catch {

    Write-Host "Nao foi possivel obter informacoes da CPU." -ForegroundColor Red
}

# ============================================================
# PLACA-MAE
# ============================================================

Mostrar-Cabecalho "PLACA-MAE"

try {

    Write-Host "Fabricante         : $($placaMae.Manufacturer)"
    Write-Host "Modelo             : $($placaMae.Product)"
    Write-Host "Versao             : $($placaMae.Version)"
    Write-Host "Serial             : $($placaMae.SerialNumber)"

}
catch {

    Write-Host "Nao foi possivel obter informacoes da placa-mae." -ForegroundColor Red
}

# ============================================================
# BIOS / UEFI
# ============================================================

Mostrar-Cabecalho "BIOS / UEFI"

try {

    $dataBIOS = $bios.ReleaseDate

    if ($dataBIOS) {

        try {

            $dataBIOSFormatada =
                [Management.ManagementDateTimeConverter]::ToDateTime(
                    $dataBIOS
                )
        }
        catch {

            $dataBIOSFormatada = $dataBIOS
        }
    }
    else {

        $dataBIOSFormatada = "Nao informado"
    }

    Write-Host "Fabricante         : $($bios.Manufacturer)"
    Write-Host "Versao             : $($bios.SMBIOSBIOSVersion)"
    Write-Host "BIOS Version       : $($bios.Version)"
    Write-Host "Data               : $dataBIOSFormatada"
    Write-Host "Serial             : $($bios.SerialNumber)"

}
catch {

    Write-Host "Nao foi possivel obter informacoes da BIOS." -ForegroundColor Red
}

# ============================================================
# MODO DE BOOT
# ============================================================

Mostrar-Cabecalho "FIRMWARE / BOOT"

try {

    $firmwareTipo = (
        Get-ItemProperty `
            "HKLM:\SYSTEM\CurrentControlSet\Control" `
            -Name PEFirmwareType
    ).PEFirmwareType

    switch ($firmwareTipo) {

        1 {
            $modoFirmware = "Legacy BIOS"
        }

        2 {
            $modoFirmware = "UEFI"
        }

        default {
            $modoFirmware = "Desconhecido"
        }
    }

    Write-Host "Modo de firmware   : $modoFirmware"

    if ($modoFirmware -eq "UEFI") {

        Mostrar-Status `
            "OK" `
            "Sistema inicializado em UEFI."

    }
    elseif ($modoFirmware -eq "Legacy BIOS") {

        Mostrar-Status `
            "ATENCAO" `
            "Sistema inicializado em Legacy BIOS."

    }
    else {

        Mostrar-Status `
            "ATENCAO" `
            "Nao foi possivel identificar o modo de firmware."
    }

}
catch {

    Write-Host "Nao foi possivel identificar o modo de firmware." -ForegroundColor Red
}

# ============================================================
# SECURE BOOT
# ============================================================

Mostrar-Cabecalho "SECURE BOOT"

try {

    $secureBoot = Confirm-SecureBootUEFI

    if ($secureBoot -eq $true) {

        Write-Host "Secure Boot        : Ativado"

        Mostrar-Status `
            "OK" `
            "Secure Boot esta ativado."

    }
    else {

        Write-Host "Secure Boot        : Desativado"

        Mostrar-Status `
            "ATENCAO" `
            "Secure Boot esta desativado."

    }

}
catch {

    Write-Host "Secure Boot        : Nao disponivel" -ForegroundColor Yellow

    Write-Host ""
    Write-Host "Possivel motivo:" -ForegroundColor Yellow
    Write-Host "- Sistema em Legacy BIOS" -ForegroundColor Yellow
    Write-Host "- Firmware nao suporta Secure Boot" -ForegroundColor Yellow
    Write-Host "- Consulta nao disponivel neste equipamento" -ForegroundColor Yellow
}

# ============================================================
# TPM
# ============================================================

Mostrar-Cabecalho "TPM"

try {

    $tpm = Get-Tpm

    if ($tpm.TpmPresent) {

        Write-Host "TPM presente       : Sim"
        Write-Host "TPM pronto         : $($tpm.TpmReady)"
        Write-Host "TPM habilitado     : $($tpm.TpmEnabled)"
        Write-Host "TPM ativado        : $($tpm.TpmActivated)"

        if ($tpm.TpmReady) {

            Mostrar-Status `
                "OK" `
                "TPM presente e pronto para uso."
        }
        else {

            Mostrar-Status `
                "ATENCAO" `
                "TPM presente, mas nao esta pronto."
        }
    }
    else {

        Write-Host "TPM presente       : Nao"

        Mostrar-Status `
            "ATENCAO" `
            "TPM nao foi detectado."
    }

}
catch {

    Write-Host "Nao foi possivel consultar o TPM." -ForegroundColor Red
}

# ============================================================
# WINDOWS
# ============================================================

Mostrar-Cabecalho "WINDOWS"

try {

    $installDate = $windows.InstallDate

    Write-Host "Edicao             : $($windows.Caption)"
    Write-Host "Versao             : $($windows.Version)"
    Write-Host "Build              : $($windows.BuildNumber)"
    Write-Host "Arquitetura        : $($windows.OSArchitecture)"
    Write-Host "Instalacao         : $installDate"

}
catch {

    Write-Host "Nao foi possivel obter informacoes do Windows." -ForegroundColor Red
}

# ============================================================
# UPTIME
# ============================================================

Mostrar-Cabecalho "UPTIME"

try {

    $ultimoBoot = $windows.LastBootUpTime
    $uptime = (Get-Date) - $ultimoBoot

    Write-Host "Ultimo boot        : $ultimoBoot"
    Write-Host "Dias               : $($uptime.Days)"
    Write-Host "Horas              : $($uptime.Hours)"
    Write-Host "Minutos            : $($uptime.Minutes)"

    if ($uptime.Days -ge 30) {

        Mostrar-Status `
            "CRITICO" `
            "Mais de 30 dias sem reiniciar."

        Adicionar-Resultado `
            "Uptime" `
            "CRITICO" `
            "$($uptime.Days) dias sem reiniciar" `
            0
    }

    elseif ($uptime.Days -ge 15) {

        Mostrar-Status `
            "ATENCAO" `
            "Mais de 15 dias sem reiniciar."

        Adicionar-Resultado `
            "Uptime" `
            "ATENCAO" `
            "$($uptime.Days) dias sem reiniciar" `
            5
    }

    else {

        Mostrar-Status `
            "OK" `
            "Uptime dentro do esperado."

        Adicionar-Resultado `
            "Uptime" `
            "OK" `
            "$($uptime.Days) dias" `
            10
    }

}
catch {

    Mostrar-Status `
        "ATENCAO" `
        "Nao foi possivel calcular o uptime."
}

# ============================================================
# MEMORIA RAM
# ============================================================

Mostrar-Cabecalho "MEMORIA RAM"

try {

    $totalRAM = $computador.TotalPhysicalMemory

    $livreRAM = $windows.FreePhysicalMemory * 1KB

    $usadaRAM = $totalRAM - $livreRAM

    $totalRAMGB = Formatar-GB $totalRAM
    $usadaRAMGB = Formatar-GB $usadaRAM
    $livreRAMGB = Formatar-GB $livreRAM

    $ramPercentual = [math]::Round(
        ($usadaRAM / $totalRAM) * 100,
        0
    )

    Write-Host "Total              : $totalRAMGB GB"
    Write-Host "Em uso             : $usadaRAMGB GB"
    Write-Host "Disponivel         : $livreRAMGB GB"
    Write-Host "Uso                : $ramPercentual%"
    Write-Host ""

    $modulosRAM = Get-CimInstance Win32_PhysicalMemory

    $quantidadeModulos = @($modulosRAM).Count

    Write-Host "Modulos instalados : $quantidadeModulos"
    Write-Host ""

    $numeroModulo = 1

    foreach ($modulo in $modulosRAM) {

        $capacidade = Formatar-GB $modulo.Capacity

        Write-Host "Modulo $numeroModulo"
        Write-Host "  Capacidade       : $capacidade GB"
        Write-Host "  Fabricante       : $($modulo.Manufacturer)"
        Write-Host "  Part Number      : $($modulo.PartNumber)"
        Write-Host "  Velocidade       : $($modulo.Speed) MHz"
        Write-Host "  Slot             : $($modulo.DeviceLocator)"
        Write-Host ""

        $numeroModulo++
    }

    if ($livreRAMGB -lt 1) {

        Mostrar-Status `
            "CRITICO" `
            "Memoria disponivel muito baixa."

        Adicionar-Resultado `
            "RAM" `
            "CRITICO" `
            "$livreRAMGB GB disponiveis" `
            0
    }

    elseif ($livreRAMGB -lt 2) {

        Mostrar-Status `
            "ATENCAO" `
            "Pouca memoria disponivel."

        Adicionar-Resultado `
            "RAM" `
            "ATENCAO" `
            "$livreRAMGB GB disponiveis" `
            5
    }

    else {

        Mostrar-Status `
            "OK" `
            "Memoria disponivel adequada."

        Adicionar-Resultado `
            "RAM" `
            "OK" `
            "$livreRAMGB GB disponiveis" `
            10
    }

}
catch {

    Mostrar-Status `
        "ATENCAO" `
        "Nao foi possivel analisar a memoria."
}

# ============================================================
# TOP PROCESSOS - MEMORIA
# ============================================================

Mostrar-Cabecalho "TOP PROCESSOS - MEMORIA"

try {

    $processosRAM = Get-Process |
        Sort-Object WorkingSet64 -Descending |
        Select-Object -First 5

    Write-Host ""
    Write-Host ("{0,-30} {1,15}" -f "Processo", "Memoria")
    Write-Host ("-" * 47) -ForegroundColor DarkMagenta

    foreach ($processo in $processosRAM) {

        $memoriaMB = [math]::Round(
            $processo.WorkingSet64 / 1MB,
            0
        )

        Write-Host (
            "{0,-30} {1,10} MB" -f `
            $processo.ProcessName,
            $memoriaMB
        )
    }

}
catch {

    Write-Host "Nao foi possivel obter os processos." -ForegroundColor Red
}

# ============================================================
# CPU - USO ATUAL
# ============================================================

Mostrar-Cabecalho "USO DA CPU"

try {

    $cpuLoad = (
        Get-CimInstance Win32_Processor |
        Measure-Object LoadPercentage -Average
    ).Average

    $cpuLoad = [math]::Round(
        $cpuLoad,
        0
    )

    Write-Host "Uso atual da CPU  : $cpuLoad%"

    if ($cpuLoad -ge 90) {

        Mostrar-Status `
            "CRITICO" `
            "CPU com uso muito elevado."

        Adicionar-Resultado `
            "CPU" `
            "CRITICO" `
            "Uso da CPU: $cpuLoad%" `
            0
    }

    elseif ($cpuLoad -ge 75) {

        Mostrar-Status `
            "ATENCAO" `
            "CPU com uso elevado."

        Adicionar-Resultado `
            "CPU" `
            "ATENCAO" `
            "Uso da CPU: $cpuLoad%" `
            5
    }

    else {

        Mostrar-Status `
            "OK" `
            "Uso da CPU dentro do normal."

        Adicionar-Resultado `
            "CPU" `
            "OK" `
            "Uso da CPU: $cpuLoad%" `
            10
    }

}
catch {

    Mostrar-Status `
        "ATENCAO" `
        "Nao foi possivel medir a CPU."
}

# ============================================================
# TOP PROCESSOS - CPU
# ============================================================

Mostrar-Cabecalho "TOP PROCESSOS - CPU"

try {

    $processosAntes = @{}

    Get-Process | ForEach-Object {

        try {

            $processosAntes[$_.Id] = @{
                Nome = $_.ProcessName
                CPU  = $_.CPU
            }

        }
        catch {}
    }

    Start-Sleep -Seconds 2

    $processosDepois = @()

    Get-Process | ForEach-Object {

        try {

            if ($processosAntes.ContainsKey($_.Id)) {

                $cpuInicial = $processosAntes[$_.Id].CPU
                $cpuFinal = $_.CPU

                if (
                    $null -ne $cpuInicial -and
                    $null -ne $cpuFinal
                ) {

                    $diferencaCPU = $cpuFinal - $cpuInicial

                    if ($diferencaCPU -ge 0) {

                        $processosDepois += [PSCustomObject]@{
                            Nome = $_.ProcessName
                            PID  = $_.Id
                            CPU  = $diferencaCPU
                        }
                    }
                }
            }

        }
        catch {}
    }

    $topCPU = $processosDepois |
        Sort-Object CPU -Descending |
        Select-Object -First 5

    Write-Host ""
    Write-Host "Processos que mais utilizaram CPU durante a medicao:"
    Write-Host ""

    Write-Host ("{0,-30} {1,10}" -f "Processo", "CPU/s")

    Write-Host ("-" * 45) -ForegroundColor DarkMagenta

    foreach ($processo in $topCPU) {

        Write-Host (
            "{0,-30} {1,8}" -f `
            $processo.Nome,
            ([math]::Round($processo.CPU, 2))
        )
    }

}
catch {

    Write-Host "Nao foi possivel medir os processos." -ForegroundColor Red
}

# ============================================================
# ARMAZENAMENTO
# ============================================================

Mostrar-Cabecalho "ARMAZENAMENTO"

try {

    $discos = Get-CimInstance Win32_LogicalDisk `
        -Filter "DriveType=3"

    foreach ($disco in $discos) {

        if ($disco.Size -le 0) {
            continue
        }

        $totalGB = Formatar-GB $disco.Size

        $livreGB = Formatar-GB $disco.FreeSpace

        $livrePercentual = [math]::Round(
            ($disco.FreeSpace / $disco.Size) * 100,
            0
        )

        Write-Host ""
        Write-Host "Disco: $($disco.DeviceID)"
        Write-Host "Total: $totalGB GB"
        Write-Host "Livre: $livreGB GB"
        Write-Host "Livre: $livrePercentual%"

        if ($livrePercentual -lt 10) {

            Mostrar-Status `
                "CRITICO" `
                "$($disco.DeviceID) com pouco espaco."

            Adicionar-Resultado `
                "Disco $($disco.DeviceID)" `
                "CRITICO" `
                "$livrePercentual% livre" `
                0
        }

        elseif ($livrePercentual -lt 20) {

            Mostrar-Status `
                "ATENCAO" `
                "$($disco.DeviceID) com espaco reduzido."

            Adicionar-Resultado `
                "Disco $($disco.DeviceID)" `
                "ATENCAO" `
                "$livrePercentual% livre" `
                5
        }

        else {

            Mostrar-Status `
                "OK" `
                "$($disco.DeviceID) com espaco adequado."

            Adicionar-Resultado `
                "Disco $($disco.DeviceID)" `
                "OK" `
                "$livrePercentual% livre" `
                10
        }
    }

}
catch {

    Mostrar-Status `
        "ATENCAO" `
        "Nao foi possivel analisar os discos."
}

# ============================================================
# SAUDE DOS DISCOS FISICOS
# ============================================================

Mostrar-Cabecalho "SAUDE DOS DISCOS FISICOS"

try {

    $discosFisicos = Get-PhysicalDisk

    if ($discosFisicos) {

        foreach ($discoFisico in $discosFisicos) {

            Write-Host ""
            Write-Host "Disco       : $($discoFisico.FriendlyName)"
            Write-Host "Tipo        : $($discoFisico.MediaType)"
            Write-Host "Tamanho     : $(Formatar-GB $discoFisico.Size) GB"
            Write-Host "Status      : $($discoFisico.HealthStatus)"
            Write-Host "Operacional : $($discoFisico.OperationalStatus -join ', ')"

            if ($discoFisico.HealthStatus -eq "Healthy") {

                Mostrar-Status `
                    "OK" `
                    "Saude do disco normal."

            }
            elseif ($discoFisico.HealthStatus) {

                Mostrar-Status `
                    "ATENCAO" `
                    "Windows reportou estado: $($discoFisico.HealthStatus)"
            }
        }
    }
    else {

        Write-Host "Nenhum disco fisico foi retornado pelo Windows." -ForegroundColor DarkCyan
    }

}
catch {

    Write-Host "Consulta de saude fisica nao disponivel neste equipamento." -ForegroundColor Yellow
}

# ============================================================
# BATERIA
# ============================================================

Mostrar-Cabecalho "BATERIA"

try {

    $bateria = Get-CimInstance Win32_Battery

    if ($bateria) {

        $carga = $bateria.EstimatedChargeRemaining

        $statusBateria = $bateria.BatteryStatus

        Write-Host "Carga              : $carga%"

        switch ($statusBateria) {

            1 {
                $estadoBateria = "Descarregando"
            }

            2 {
                $estadoBateria = "AC / Carregando"
            }

            3 {
                $estadoBateria = "Totalmente carregada"
            }

            4 {
                $estadoBateria = "Baixa"
            }

            5 {
                $estadoBateria = "Criticamente baixa"
            }

            6 {
                $estadoBateria = "Carregando"
            }

            7 {
                $estadoBateria = "Carregando / alta"
            }

            8 {
                $estadoBateria = "Carregando / baixa"
            }

            9 {
                $estadoBateria = "Carregando / critica"
            }

            10 {
                $estadoBateria = "Indefinido"
            }

            11 {
                $estadoBateria = "Parcialmente carregada"
            }

            default {
                $estadoBateria = "Desconhecido"
            }
        }

        Write-Host "Estado             : $estadoBateria"

        if ($carga -lt 15 -and $statusBateria -eq 1) {

            Mostrar-Status `
                "ATENCAO" `
                "Bateria com carga baixa."
        }
        else {

            Mostrar-Status `
                "OK" `
                "Bateria sem alerta imediato."
        }
    }
    else {

        Write-Host "Equipamento sem bateria detectada." -ForegroundColor DarkCyan
    }

}
catch {

    Write-Host "Nao foi possivel consultar a bateria." -ForegroundColor Red
}

# ============================================================
# RESUMO
# ============================================================

Mostrar-Cabecalho "RESUMO DO DIAGNOSTICO"

$criticos = @(
    $Resultados |
    Where-Object {
        $_.Status -eq "CRITICO"
    }
)

$alertas = @(
    $Resultados |
    Where-Object {
        $_.Status -eq "ATENCAO"
    }
)

$ok = @(
    $Resultados |
    Where-Object {
        $_.Status -eq "OK"
    }
)

Write-Host ""
Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor DarkMagenta
Write-Host "║                    DIAGNOSTIC SUMMARY                     ║" -ForegroundColor Magenta
Write-Host "╠════════════════════════════════════════════════════════════╣" -ForegroundColor DarkMagenta

Write-Host "║ " -ForegroundColor DarkMagenta -NoNewline
Write-Host ("ONLINE      : {0,-42}" -f $ok.Count) -ForegroundColor Green -NoNewline
Write-Host "║" -ForegroundColor DarkMagenta

Write-Host "║ " -ForegroundColor DarkMagenta -NoNewline
Write-Host ("WARNINGS    : {0,-42}" -f $alertas.Count) -ForegroundColor Yellow -NoNewline
Write-Host "║" -ForegroundColor DarkMagenta

Write-Host "║ " -ForegroundColor DarkMagenta -NoNewline
Write-Host ("CRITICAL    : {0,-42}" -f $criticos.Count) -ForegroundColor Red -NoNewline
Write-Host "║" -ForegroundColor DarkMagenta

Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor DarkMagenta

# ============================================================
# PONTOS CRITICOS
# ============================================================

if ($criticos.Count -gt 0) {

    Write-Host ""
    Write-Host "CRITICAL FINDINGS" -ForegroundColor Red
    Write-Host "────────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta

    foreach ($item in $criticos) {

        Write-Host ""
        Write-Host "[CRITICAL]" -ForegroundColor Red
        Write-Host "Categoria : $($item.Categoria)" -ForegroundColor Gray
        Write-Host "Problema  : $($item.Mensagem)" -ForegroundColor Gray
    }
}

# ============================================================
# PONTOS DE ATENCAO
# ============================================================

if ($alertas.Count -gt 0) {

    Write-Host ""
    Write-Host "WARNING FINDINGS" -ForegroundColor Yellow
    Write-Host "────────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta

    foreach ($item in $alertas) {

        Write-Host ""
        Write-Host "[WARNING]" -ForegroundColor Yellow
        Write-Host "Categoria : $($item.Categoria)" -ForegroundColor Gray
        Write-Host "Problema  : $($item.Mensagem)" -ForegroundColor Gray
    }
}

# ============================================================
# RECOMMENDED ACTIONS
# ============================================================

if ($criticos.Count -gt 0 -or $alertas.Count -gt 0) {

    Write-Host ""
    Write-Host "RECOMMENDED ACTIONS" -ForegroundColor Magenta
    Write-Host "────────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta

    foreach ($item in $Resultados) {

        if (
            $item.Status -ne "CRITICO" -and
            $item.Status -ne "ATENCAO"
        ) {
            continue
        }

        Write-Host ""
        Write-Host "[$($item.Status)] $($item.Categoria)" -ForegroundColor $(
            if ($item.Status -eq "CRITICO") {
                "Red"
            }
            else {
                "Yellow"
            }
        )

        Write-Host "Problema : $($item.Mensagem)" -ForegroundColor Gray

        switch -Wildcard ($item.Categoria) {

            "CPU*" {

                Write-Host "Acao    : Verificar processos com alto consumo de CPU." -ForegroundColor Cyan
            }

            "RAM*" {

                Write-Host "Acao    : Verificar processos e consumo de memoria." -ForegroundColor Cyan
            }

            "Uptime*" {

                Write-Host "Acao    : Avaliar reinicializacao do equipamento." -ForegroundColor Cyan
            }

            "Disco*" {

                Write-Host "Acao    : Liberar espaco ou avaliar necessidade de expansao." -ForegroundColor Cyan
            }

            default {

                Write-Host "Acao    : Realizar analise tecnica da categoria." -ForegroundColor Cyan
            }
        }
    }
}

# ============================================================
# SAUDE GERAL
# ============================================================

$totalPontos = $Resultados.Count * 10

$pontosObtidos = (
    $Resultados |
    Measure-Object -Property Pontuacao -Sum
).Sum

if ($totalPontos -gt 0) {

    $saude = [math]::Round(
        ($pontosObtidos / $totalPontos) * 100,
        0
    )

}
else {

    $saude = 0
}

if ($saude -ge 85) {

    $corSaude = "Green"
    $statusSaude = "HEALTHY"

}
elseif ($saude -ge 60) {

    $corSaude = "Yellow"
    $statusSaude = "ATTENTION"

}
else {

    $corSaude = "Red"
    $statusSaude = "CRITICAL"

}

# ============================================================
# HEALTH INDEX
# ============================================================

Write-Host ""
Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor DarkCyan
Write-Host "║                    SYSTEM HEALTH INDEX                    ║" -ForegroundColor Cyan
Write-Host "╠════════════════════════════════════════════════════════════╣" -ForegroundColor DarkCyan

Write-Host "║ " -ForegroundColor DarkCyan -NoNewline
Write-Host ("HEALTH SCORE : {0,3} / 100" -f $saude) -ForegroundColor $corSaude -NoNewline
Write-Host "                                      ║" -ForegroundColor DarkCyan

Write-Host "║ " -ForegroundColor DarkCyan -NoNewline
Write-Host ("STATUS       : {0,-42}" -f $statusSaude) -ForegroundColor $corSaude -NoNewline
Write-Host "║" -ForegroundColor DarkCyan

Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor DarkCyan

# ============================================================
# RESULTADO FINAL
# ============================================================

Write-Host ""

if ($criticos.Count -gt 0) {

    Write-Host "RESULTADO: NECESSITA ATENCAO IMEDIATA" -ForegroundColor Red

}
elseif ($alertas.Count -gt 0) {

    Write-Host "RESULTADO: ATENCAO RECOMENDADA" -ForegroundColor Yellow

}
else {

    Write-Host "RESULTADO: COMPUTADOR SAUDAVEL" -ForegroundColor Green
}

# ============================================================
# TEMPO DE EXECUCAO
# ============================================================

$FimDiagnostico = Get-Date

$TempoDiagnostico = $FimDiagnostico - $InicioDiagnostico

Write-Host ""
Write-Host "SCAN TIME : $($TempoDiagnostico.Minutes)m $($TempoDiagnostico.Seconds)s" -ForegroundColor DarkCyan

# ============================================================
# INVENTÁRIO DA MÁQUINA
# ============================================================

Write-Host ""
Write-Host "Deseja gerar o arquivo de identificação desta máquina?"
Write-Host ""
Write-Host "[S] Sim"
Write-Host "[N] Não"
Write-Host ""

$Resposta = Read-Host "Digite sua opção"

if ($Resposta -match '^[Ss]$') {

    $InventoryModule = Join-Path $PSScriptRoot ".\Inventory-Log.ps1"

    if (Test-Path $InventoryModule) {
        Write-Host ""
        Write-Host "[*] Gerando identificação da máquina..." -ForegroundColor Cyan

        & $InventoryModule

        Write-Host ""
        Write-Host "[+] Arquivo de identificação gerado com sucesso." -ForegroundColor Green
    }
    else {
        Write-Host ""
        Write-Host "[!] Módulo de inventário não encontrado." -ForegroundColor Red
    }
}
else {
    Write-Host ""
    Write-Host "[*] Geração do inventário ignorada." -ForegroundColor Yellow
}

# ============================================================
# CONTINUAÇÃO DO ISAAC
# ============================================================

Write-Host ""
Write-Host "[+] Continuando fluxo do diagnóstico..." -ForegroundColor Cyan

# restante do seu código...

# ============================================================
# FINAL
# ============================================================

Write-Host ""
Write-Host "┌────────────────────────────────────────────────────────────┐" -ForegroundColor DarkCyan
Write-Host "│ " -ForegroundColor DarkCyan -NoNewline
Write-Host "DIAGNOSTIC SESSION TERMINATED" -ForegroundColor Cyan -NoNewline
Write-Host "                          │" -ForegroundColor DarkCyan

Write-Host "│ " -ForegroundColor DarkCyan -NoNewline
Write-Host "ISAAC // INTELLIGENT SYSTEM ANALYSIS & AUTOMATED CONTROL" -ForegroundColor Magenta -NoNewline
Write-Host "                           │" -ForegroundColor DarkCyan

Write-Host "│ " -ForegroundColor DarkCyan -NoNewline
Write-Host "VERSION: $DiagnosisVersion" -ForegroundColor Gray -NoNewline
Write-Host "                                      │" -ForegroundColor DarkCyan

Write-Host "└────────────────────────────────────────────────────────────┘" -ForegroundColor DarkCyan

Write-Host ""

Read-Host "Pressione ENTER para fechar"