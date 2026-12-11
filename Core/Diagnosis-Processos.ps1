# ============================================================
# SOLUPT // DIAGNOSIS TOOLKIT
# PROCESS ANALYSIS & MANAGEMENT
# PowerShell 5.1+
# ============================================================

Clear-Host

$ErrorActionPreference = "SilentlyContinue"

# ============================================================
# CONFIGURACAO
# ============================================================

$DiagnosisName = "I.S.A.A.C // INTELLIGENT SYSTEM ANALYSIS
          & AUTOMATED CONTROL"
$DiagnosisVersion = "v3.0.0"

# ============================================================
# INTERFACE
# ============================================================

function Mostrar-Banner {

   Write-Host @"
██████╗ ██████╗  ██████╗  ██████╗███████╗███████╗███████╗
██╔══██╗██╔══██╗██╔═══██╗██╔════╝██╔════╝██╔════╝██╔════╝
██████╔╝██████╔╝██║   ██║██║     █████╗  ███████╗███████╗
██╔═══╝ ██╔══██╗██║   ██║██║     ██╔══╝  ╚════██║╚════██║
██║     ██║  ██║╚██████╔╝╚██████╗███████╗███████║███████║
╚═╝     ╚═╝  ╚═╝ ╚═════╝  ╚═════╝╚══════╝╚══════╝╚══════╝
"@ -ForegroundColor Cyan

    Write-Host ""
    Write-Host "        $DiagnosisName v$DiagnosisVersion" -ForegroundColor Cyan
    Write-Host "        PROCESS DIAGNOSTIC INTERFACE :: ONLINE" -ForegroundColor DarkCyan
    Write-Host "        --------------------------------------------------------" -ForegroundColor DarkMagenta
    Write-Host ""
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
    Write-Host ""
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
# ADMIN
# ============================================================

function Testar-Administrador {

    try {

        $identidade = [Security.Principal.WindowsIdentity]::GetCurrent()

        $principal = New-Object Security.Principal.WindowsPrincipal($identidade)

        return $principal.IsInRole(
            [Security.Principal.WindowsBuiltInRole]::Administrator
        )

    }
    catch {

        return $false
    }
}

function Solicitar-Administrador {

    if (-not (Testar-Administrador)) {

        Write-Host ""
        Write-Host "  [ " -ForegroundColor DarkCyan -NoNewline
        Write-Host "WARN" -ForegroundColor Yellow -NoNewline
        Write-Host " ] " -ForegroundColor DarkCyan -NoNewline
        Write-Host "Esta operacao requer privilegios administrativos." -ForegroundColor Yellow

        Write-Host ""
        Write-Host "  [ " -ForegroundColor DarkCyan -NoNewline
        Write-Host "INFO" -ForegroundColor Cyan -NoNewline
        Write-Host " ] " -ForegroundColor DarkCyan -NoNewline
        Write-Host "Solicitando elevacao de privilegios..." -ForegroundColor Gray

        try {

            $argumentos = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""

            Start-Process powershell.exe `
                -Verb RunAs `
                -ArgumentList $argumentos

        }
        catch {

            Write-Host ""
            Write-Host "Falha ao solicitar privilegios administrativos." -ForegroundColor Red
            Read-Host "Pressione ENTER para fechar"
        }

        exit
    }
}

# ============================================================
# MENU PRINCIPAL
# ============================================================

function Mostrar-Menu {

    Clear-Host

    Mostrar-Banner

    Mostrar-Cabecalho "PROCESS MANAGEMENT"

    Write-Host "  [1] " -ForegroundColor Cyan -NoNewline
    Write-Host "Top processos - CPU" -ForegroundColor Gray

    Write-Host "  [2] " -ForegroundColor Cyan -NoNewline
    Write-Host "Top processos - RAM" -ForegroundColor Gray

    Write-Host "  [3] " -ForegroundColor Cyan -NoNewline
    Write-Host "Pesquisar processo" -ForegroundColor Gray

    Write-Host "  [4] " -ForegroundColor Cyan -NoNewline
    Write-Host "Encerrar processo" -ForegroundColor Gray

    Write-Host "  [5] " -ForegroundColor Cyan -NoNewline
    Write-Host "Listar processos" -ForegroundColor Gray

    Write-Host "  [0] " -ForegroundColor Magenta -NoNewline
    Write-Host "Sair" -ForegroundColor Gray

    Write-Host ""
    Write-Host "────────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta
    Write-Host ""
}

# ============================================================
# TOP PROCESSOS - CPU
# ============================================================

function Mostrar-TopCPU {

    Clear-Host

    Mostrar-Banner

    Mostrar-Cabecalho "TOP PROCESSOS - CPU"

    try {

        $processos = Get-Process |
            Where-Object {
                $null -ne $_.CPU
            } |
            Sort-Object CPU -Descending |
            Select-Object -First 10

        if ($processos) {

            Write-Host ""
            Write-Host ("{0,-35} {1,12}" -f "PROCESSO", "CPU") -ForegroundColor Cyan
            Write-Host ("-" * 50) -ForegroundColor DarkMagenta

            foreach ($processo in $processos) {

                $cpu = [math]::Round(
                    $processo.CPU,
                    1
                )

                Write-Host (
                    "{0,-35} {1,10}s" -f
                    $processo.ProcessName,
                    $cpu
                ) -ForegroundColor Gray
            }

            Write-Host ""

            Mostrar-Status `
                "OK" `
                "Top 10 processos por tempo acumulado de CPU."

        }
        else {

            Mostrar-Status `
                "ATENCAO" `
                "Nao foi possivel obter informacoes de CPU."
        }

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Falha ao consultar processos."
    }

    Write-Host ""
    Read-Host "Pressione ENTER para continuar"
}

# ============================================================
# TOP PROCESSOS - RAM
# ============================================================

function Mostrar-TopRAM {

    Clear-Host

    Mostrar-Banner

    Mostrar-Cabecalho "TOP PROCESSOS - RAM"

    try {

        $processos = Get-Process |
            Sort-Object WorkingSet64 -Descending |
            Select-Object -First 10

        if ($processos) {

            Write-Host ""
            Write-Host ("{0,-35} {1,12}" -f "PROCESSO", "MEMORIA") -ForegroundColor Cyan
            Write-Host ("-" * 50) -ForegroundColor DarkMagenta

            foreach ($processo in $processos) {

                $ram = [math]::Round(
                    $processo.WorkingSet64 / 1MB,
                    0
                )

                Write-Host (
                    "{0,-35} {1,8} MB" -f
                    $processo.ProcessName,
                    $ram
                ) -ForegroundColor Gray
            }

            Write-Host ""

            Mostrar-Status `
                "OK" `
                "Top 10 processos por consumo de memoria."

        }
        else {

            Mostrar-Status `
                "ATENCAO" `
                "Nao foi possivel obter informacoes de memoria."
        }

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Falha ao consultar processos."
    }

    Write-Host ""
    Read-Host "Pressione ENTER para continuar"
}

# ============================================================
# PESQUISAR PROCESSO
# ============================================================

function Pesquisar-Processo {

    Clear-Host

    Mostrar-Banner

    Mostrar-Cabecalho "PESQUISA DE PROCESSO"

    $nome = Read-Host "Digite o nome ou parte do processo"

    if ([string]::IsNullOrWhiteSpace($nome)) {

        Mostrar-Status `
            "ATENCAO" `
            "Nenhum termo de pesquisa informado."

        Write-Host ""
        Read-Host "Pressione ENTER para continuar"

        return
    }

    Write-Host ""

    try {

        $processos = @(
            Get-Process |
            Where-Object {
                $_.ProcessName -like "*$nome*"
            }
        )

        if ($processos.Count -gt 0) {

            foreach ($processo in $processos) {

                $ram = [math]::Round(
                    $processo.WorkingSet64 / 1MB,
                    0
                )

                Write-Host "┌────────────────────────────────────────────────────────────" -ForegroundColor DarkCyan

                Write-Host "│ PROCESSO : " -ForegroundColor DarkCyan -NoNewline
                Write-Host $processo.ProcessName -ForegroundColor Cyan

                Write-Host "│ PID      : " -ForegroundColor DarkCyan -NoNewline
                Write-Host $processo.Id -ForegroundColor Gray

                Write-Host "│ RAM      : " -ForegroundColor DarkCyan -NoNewline
                Write-Host "$ram MB" -ForegroundColor Gray

                Write-Host "└────────────────────────────────────────────────────────────" -ForegroundColor DarkCyan
                Write-Host ""
            }

            Mostrar-Status `
                "OK" `
                "$($processos.Count) processo(s) encontrado(s)."

        }
        else {

            Mostrar-Status `
                "ATENCAO" `
                "Processo nao encontrado."
        }

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Erro durante a pesquisa."
    }

    Write-Host ""
    Read-Host "Pressione ENTER para continuar"
}

# ============================================================
# ENCERRAR PROCESSO
# ============================================================

function Encerrar-Processo {

    Clear-Host

    Mostrar-Banner

    Mostrar-Cabecalho "ENCERRAR PROCESSO"

    Write-Host "Esta operacao encerra o processo imediatamente." -ForegroundColor Yellow
    Write-Host "Use somente quando necessario." -ForegroundColor DarkCyan
    Write-Host ""

    $pidProcesso = Read-Host "Digite o PID"

    if ($pidProcesso -notmatch "^\d+$") {

        Mostrar-Status `
            "ATENCAO" `
            "PID invalido."

        Write-Host ""
        Read-Host "Pressione ENTER para continuar"

        return
    }

    try {

        $processo = Get-Process -Id ([int]$pidProcesso)

        Write-Host ""
        Write-Host "Processo selecionado : $($processo.ProcessName)" -ForegroundColor Cyan
        Write-Host "PID                  : $($processo.Id)" -ForegroundColor Gray
        Write-Host ""

        $confirmacao = Read-Host "Digite SIM para confirmar"

        if ($confirmacao -ne "SIM") {

            Mostrar-Status `
                "INFO" `
                "Operacao cancelada."

            Write-Host ""
            Read-Host "Pressione ENTER para continuar"

            return
        }

        Solicitar-Administrador

        Stop-Process `
            -Id ([int]$pidProcesso) `
            -Force

        Write-Host ""

        Mostrar-Status `
            "OK" `
            "Processo encerrado com sucesso."

    }
    catch {

        Write-Host ""

        Mostrar-Status `
            "CRITICO" `
            "Nao foi possivel encerrar o processo."
    }

    Write-Host ""
    Read-Host "Pressione ENTER para continuar"
}

# ============================================================
# LISTAR PROCESSOS
# ============================================================

function Listar-Processos {

    Clear-Host

    Mostrar-Banner

    Mostrar-Cabecalho "PROCESSOS ATIVOS"

    try {

        $processos = Get-Process |
            Sort-Object ProcessName

        Write-Host ""

        Write-Host (
            "{0,-8} {1,-35} {2,12}" -f
            "PID",
            "PROCESSO",
            "RAM MB"
        ) -ForegroundColor Cyan

        Write-Host ("-" * 60) -ForegroundColor DarkMagenta

        foreach ($processo in $processos) {

            $ram = [math]::Round(
                $processo.WorkingSet64 / 1MB,
                0
            )

            Write-Host (
                "{0,-8} {1,-35} {2,10}" -f
                $processo.Id,
                $processo.ProcessName,
                $ram
            ) -ForegroundColor Gray
        }

        Write-Host ""

        Mostrar-Status `
            "OK" `
            "$(@($processos).Count) processos encontrados."

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Nao foi possivel listar os processos."
    }

    Write-Host ""
    Read-Host "Pressione ENTER para continuar"
}

# ============================================================
# EXECUCAO
# ============================================================

do {

    Mostrar-Menu

    $opcao = Read-Host "  SOLUPT >> Selecione uma opcao"

    switch ($opcao) {

        "1" {

            Mostrar-TopCPU
        }

        "2" {

            Mostrar-TopRAM
        }

        "3" {

            Pesquisar-Processo
        }

        "4" {

            Encerrar-Processo
        }

        "5" {

            Listar-Processos
        }

        "0" {

            Clear-Host

            Mostrar-Banner

            Mostrar-Cabecalho "ENCERRANDO"

            Mostrar-Status `
                "OK" `
                "Sessao de diagnostico encerrada."

            Write-Host ""
            Write-Host "SOLUPT // DIAGNOSIS TOOLKIT" -ForegroundColor Magenta
            Write-Host "PROCESS MANAGEMENT MODULE" -ForegroundColor DarkCyan
            Write-Host ""
        }

        default {

            Mostrar-Status `
                "ATENCAO" `
                "Opcao invalida."

            Start-Sleep -Seconds 1
        }
    }

} while ($opcao -ne "0")