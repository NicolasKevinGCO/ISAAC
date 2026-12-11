# ============================================================
# SOLUPT // DIAGNOSIS TOOLKIT
# RAM ANALYSIS & MEMORY HEALTH MONITORING
# PowerShell 5.1+
# ============================================================

Clear-Host

$ErrorActionPreference = "SilentlyContinue"

# ============================================================
# INTERFACE
# ============================================================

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

# ============================================================
# IDENTIFICACAO
# ============================================================

Mostrar-Cabecalho "RAM"

try {

    $computador = Get-CimInstance Win32_ComputerSystem

    $windows = Get-CimInstance Win32_OperatingSystem

    Write-Host ""
    Write-Host "HOST       : $env:COMPUTERNAME"
    Write-Host "USUARIO     : $env:USERNAME"
    Write-Host "SISTEMA     : $($windows.Caption)"
    Write-Host "ARQUITETURA : $($windows.OSArchitecture)"

}
catch {

    Mostrar-Status `
        "ATENCAO" `
        "Nao foi possivel obter a identificacao do sistema."
}

# ============================================================
# MEMORIA RAM
# ============================================================

Mostrar-Cabecalho "MEMORIA RAM"

try {

    $total = $computador.TotalPhysicalMemory

    $livre = $windows.FreePhysicalMemory * 1KB

    $usada = $total - $livre

    $totalGB = [math]::Round(
        $total / 1GB,
        2
    )

    $livreGB = [math]::Round(
        $livre / 1GB,
        2
    )

    $usadaGB = [math]::Round(
        $usada / 1GB,
        2
    )

    $uso = [math]::Round(
        ($usada / $total) * 100,
        0
    )

    Write-Host ""
    Write-Host "Total       : $totalGB GB"
    Write-Host "Em uso      : $usadaGB GB"
    Write-Host "Disponivel  : $livreGB GB"
    Write-Host "Uso         : $uso%"
    Write-Host ""

    if ($livreGB -lt 1) {

        Mostrar-Status `
            "CRITICO" `
            "Memoria disponivel muito baixa."
    }

    elseif ($livreGB -lt 2) {

        Mostrar-Status `
            "ATENCAO" `
            "Memoria disponivel baixa."
    }

    else {

        Mostrar-Status `
            "OK" `
            "Quantidade de memoria disponivel adequada."
    }

}
catch {

    Mostrar-Status `
        "ATENCAO" `
        "Nao foi possivel obter informacoes da memoria."
}

# ============================================================
# MODULOS DE MEMORIA
# ============================================================

Mostrar-Cabecalho "MODULOS DE MEMORIA"

try {

    $modulos = Get-CimInstance Win32_PhysicalMemory

    if (-not $modulos) {

        Mostrar-Status `
            "ATENCAO" `
            "Nenhum modulo de memoria detectado."
    }

    else {

        $numeroModulo = 1

        foreach ($modulo in $modulos) {

            $capacidade = [math]::Round(
                $modulo.Capacity / 1GB,
                2
            )

            Write-Host ""
            Write-Host "MODULO $numeroModulo" -ForegroundColor Magenta
            Write-Host "────────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta

            Write-Host "Fabricante : $($modulo.Manufacturer)"
            Write-Host "Modelo     : $($modulo.PartNumber)"
            Write-Host "Capacidade : $capacidade GB"
            Write-Host "Velocidade : $($modulo.Speed) MHz"
            Write-Host "Slot       : $($modulo.DeviceLocator)"

            $numeroModulo++
        }
    }

}
catch {

    Mostrar-Status `
        "ATENCAO" `
        "Nao foi possivel consultar os modulos."
}

# ============================================================
# TOP PROCESSOS - MEMORIA
# ============================================================

Mostrar-Cabecalho "TOP PROCESSOS - MEMORIA"

try {

    $processos = Get-Process |
        Sort-Object WorkingSet64 -Descending |
        Select-Object -First 10

    Write-Host ""
    Write-Host ("{0,-30} {1,12}" -f "Processo", "RAM")
    Write-Host ("-" * 45) -ForegroundColor DarkMagenta

    foreach ($processo in $processos) {

        $ramMB = [math]::Round(
            $processo.WorkingSet64 / 1MB,
            0
        )

        Write-Host (
            "{0,-30} {1,8} MB" -f `
            $processo.ProcessName,
            $ramMB
        )
    }

}
catch {

    Mostrar-Status `
        "ATENCAO" `
        "Nao foi possivel obter os processos."
}

# ============================================================
# EVENTOS RELACIONADOS A MEMORIA
# ============================================================

Mostrar-Cabecalho "EVENTOS RELACIONADOS A MEMORIA"

try {

    $eventos = Get-WinEvent -FilterHashtable @{
        LogName   = "System"
        StartTime = (Get-Date).AddDays(-7)
    } -ErrorAction SilentlyContinue |
    Where-Object {
        $_.ProviderName -match "Memory|WHEA"
    } |
    Select-Object -First 10

    if ($eventos) {

        Mostrar-Status `
            "ATENCAO" `
            "Foram encontrados eventos relacionados a memoria/hardware."

        foreach ($evento in $eventos) {

            Write-Host ""
            Write-Host "Data   : $($evento.TimeCreated)"
            Write-Host "Origem : $($evento.ProviderName)"
            Write-Host "ID     : $($evento.Id)"
        }

    }

    else {

        Mostrar-Status `
            "OK" `
            "Nenhum evento relevante encontrado nos ultimos 7 dias."
    }

}
catch {

    Mostrar-Status `
        "INFO" `
        "Nao foi possivel consultar os eventos."
}

# ============================================================
# WINDOWS MEMORY DIAGNOSTIC
# ============================================================

Mostrar-Cabecalho "TESTE DE MEMORIA DO WINDOWS"

Write-Host ""
Write-Host "[1] Executar Windows Memory Diagnostic"
Write-Host "[2] Apenas finalizar"
Write-Host ""

$opcao = Read-Host "Escolha"

if ($opcao -eq "1") {

    Write-Host ""
    Write-Host "Abrindo Diagnostico de Memoria do Windows..." -ForegroundColor Cyan

    Start-Process "mdsched.exe"
}

# ============================================================
# FINAL
# ============================================================

Write-Host ""
Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor DarkCyan
Write-Host "║ " -ForegroundColor DarkCyan -NoNewline
Write-Host "RAM DIAGNOSTIC SESSION TERMINATED" -ForegroundColor Cyan -NoNewline
Write-Host "                    ║" -ForegroundColor DarkCyan
Write-Host "║ " -ForegroundColor DarkCyan -NoNewline
Write-Host "SOLUPT // DIAGNOSIS TOOLKIT" -ForegroundColor Magenta -NoNewline
Write-Host "                           ║" -ForegroundColor DarkCyan
Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor DarkCyan

Write-Host ""

Read-Host "Pressione ENTER para fechar"