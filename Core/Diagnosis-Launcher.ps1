# ============================================================
# SOLUPT // DIAGNOSIS TOOLKIT
# MAIN DIAGNOSTIC CONSOLE
# PowerShell 5.1+
# ============================================================

$ErrorActionPreference = "SilentlyContinue"

# ============================================================
# CONFIGURACAO
# ============================================================

$PastaToolkit = Split-Path -Parent $MyInvocation.MyCommand.Path

$ToolkitName    = "I.S.A.A.C // INTELLIGENT SYSTEM ANALYSIS
          & AUTOMATED CONTROL"
$ToolkitVersion = "v3.0"

# ============================================================
# FUNCOES - INTERFACE
# ============================================================

function Mostrar-Banner {

    Clear-Host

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

    Write-Host ""
    Write-Host "        DIAGNOSTIC & SYSTEM HEALTH PLATFORM" -ForegroundColor Cyan
    Write-Host "        MAIN DIAGNOSTIC CONSOLE :: ONLINE" -ForegroundColor DarkCyan
    Write-Host "        --------------------------------------------------------" -ForegroundColor DarkMagenta

    Write-Host ""

    Write-Host "        HOST      : " -ForegroundColor DarkCyan -NoNewline
    Write-Host "$env:COMPUTERNAME" -ForegroundColor Gray

    Write-Host "        USER      : " -ForegroundColor DarkCyan -NoNewline
    Write-Host "$env:USERNAME" -ForegroundColor Gray

    Write-Host "        VERSION   : " -ForegroundColor DarkCyan -NoNewline
    Write-Host "$ToolkitVersion" -ForegroundColor Magenta

    Write-Host "        TIMESTAMP : " -ForegroundColor DarkCyan -NoNewline
    Write-Host "$(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')" -ForegroundColor Gray

    Write-Host ""
    Write-Host "        --------------------------------------------------------" -ForegroundColor DarkMagenta
    Write-Host ""
}

# ============================================================
# FUNCAO - STATUS
# ============================================================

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
# FUNCAO - TITULO DE SECAO
# ============================================================

function Mostrar-Titulo {

    param(
        [string]$Titulo
    )

    Write-Host ""
    Write-Host "  ┌────────────────────────────────────────────────────────┐" -ForegroundColor DarkMagenta
    Write-Host "  │ " -ForegroundColor DarkMagenta -NoNewline
    Write-Host $Titulo -ForegroundColor Cyan -NoNewline
    Write-Host (" " * ([math]::Max(0, 56 - $Titulo.Length))) -NoNewline
    Write-Host "│" -ForegroundColor DarkMagenta
    Write-Host "  └────────────────────────────────────────────────────────┘" -ForegroundColor DarkMagenta
    Write-Host ""
}

# ============================================================
# FUNCAO - EXECUTAR DIAGNOSTICO
# ============================================================

function Executar-Diagnosis {

    param(
        [string]$Arquivo,
        [string]$Nome
    )

    $CaminhoCompleto = Join-Path $PastaToolkit $Arquivo

    Mostrar-Titulo "INICIANDO DIAGNOSTICO"

    Write-Host "  Modulo : " -ForegroundColor DarkCyan -NoNewline
    Write-Host $Nome -ForegroundColor Cyan

    Write-Host "  Arquivo: " -ForegroundColor DarkCyan -NoNewline
    Write-Host $Arquivo -ForegroundColor Gray

    Write-Host ""

    if (-not (Test-Path $CaminhoCompleto)) {

        Mostrar-Status `
            "CRITICO" `
            "Modulo nao encontrado."

        Write-Host ""
        Write-Host "  Caminho esperado:" -ForegroundColor Yellow
        Write-Host "  $CaminhoCompleto" -ForegroundColor Gray

        Write-Host ""
        Read-Host "Pressione ENTER para voltar ao menu"

        return
    }

    Mostrar-Status `
        "OK" `
        "Modulo localizado."

    Write-Host ""
    Write-Host "  Executando diagnostico..." -ForegroundColor Cyan
    Write-Host ""

    try {

        & powershell.exe `
            -NoProfile `
            -ExecutionPolicy Bypass `
            -File $CaminhoCompleto

        $codigoSaida = $LASTEXITCODE

        Write-Host ""

        if ($codigoSaida -eq 0 -or $null -eq $codigoSaida) {

            Mostrar-Status `
                "OK" `
                "Modulo finalizado."
        }
        else {

            Mostrar-Status `
                "ATENCAO" `
                "Modulo finalizado com codigo $codigoSaida."
        }

    }
    catch {

        Write-Host ""

        Mostrar-Status `
            "CRITICO" `
            "Falha ao executar o diagnostico."

        Write-Host ""
        Write-Host "  Detalhes:" -ForegroundColor DarkCyan
        Write-Host "  $($_.Exception.Message)" -ForegroundColor Red
    }

    Write-Host ""
    Read-Host "Pressione ENTER para voltar ao menu"
}

# ============================================================
# FUNCAO - VERIFICAR MODULOS
# ============================================================

function Verificar-Modulos {

    $arquivos = @(
        "Diagnosis.ps1",
        "Diagnosis-RAM.ps1",
        "Diagnosis-Disk.ps1",
        "Diagnosis-Rede.ps1",
        "Diagnosis-Windows.ps1",
        "Diagnosis-Drivers.ps1",
        "Diagnosis-Servicos.ps1",
        "Diagnosis-Startup.ps1",
        "Diagnosis-Processos.ps1"
	"Diagnosis-Suporte.ps1"
    )

    $encontrados = 0

    foreach ($arquivo in $arquivos) {

        if (Test-Path (Join-Path $PastaToolkit $arquivo)) {

            $encontrados++
        }
    }

    return $encontrados
}

# ============================================================
# FUNCAO - MENU
# ============================================================

function Mostrar-Menu {

    Mostrar-Banner

    $modulos = Verificar-Modulos

    Write-Host "  SYSTEM MODULES" -ForegroundColor DarkCyan
    Write-Host "  --------------------------------------------------------" -ForegroundColor DarkMagenta
    Write-Host ""

    Write-Host "  [1] " -ForegroundColor Cyan -NoNewline
    Write-Host "DIAGNOSTICO GERAL" -ForegroundColor Gray

    Write-Host "  [2] " -ForegroundColor Cyan -NoNewline
    Write-Host "DIAGNOSTICO DE RAM" -ForegroundColor Gray

    Write-Host "  [3] " -ForegroundColor Cyan -NoNewline
    Write-Host "DIAGNOSTICO DE DISCO" -ForegroundColor Gray

    Write-Host "  [4] " -ForegroundColor Cyan -NoNewline
    Write-Host "DIAGNOSTICO DE REDE" -ForegroundColor Gray

    Write-Host "  [5] " -ForegroundColor Cyan -NoNewline
    Write-Host "DIAGNOSTICO DO WINDOWS" -ForegroundColor Gray

    Write-Host "  [6] " -ForegroundColor Cyan -NoNewline
    Write-Host "DIAGNOSTICO DE DRIVERS" -ForegroundColor Gray

    Write-Host "  [7] " -ForegroundColor Cyan -NoNewline
    Write-Host "DIAGNOSTICO DE SERVICOS" -ForegroundColor Gray

    Write-Host "  [8] " -ForegroundColor Cyan -NoNewline
    Write-Host "DIAGNOSTICO DE INICIALIZACAO" -ForegroundColor Gray

    Write-Host "  [9] " -ForegroundColor Cyan -NoNewline
    Write-Host "DIAGNOSTICO DE PROCESSOS" -ForegroundColor Gray

    Write-Host "  [10] " -ForegroundColor Cyan -NoNewline
    Write-Host "CONFIGURAR CONTA DE SUPORTE" -ForegroundColor Gray

    Write-Host ""

    Write-Host "  [0] " -ForegroundColor Magenta -NoNewline
    Write-Host "ENCERRAR TOOLKIT" -ForegroundColor Gray

    Write-Host ""

    Write-Host "  --------------------------------------------------------" -ForegroundColor DarkMagenta

    Write-Host ""
    Write-Host "  MODULE STATUS: " -ForegroundColor DarkCyan -NoNewline

    if ($modulos -eq 10) {

        Write-Host "ALL SYSTEMS ONLINE" -ForegroundColor Green
    }
    elseif ($modulos -gt 0) {

        Write-Host "$modulos/10 MODULES ONLINE" -ForegroundColor Yellow
    }
    else {

        Write-Host "NO MODULES FOUND" -ForegroundColor Red
    }

    Write-Host ""

    return Read-Host "  SOLUPT :: Selecione uma opcao"
}

# ============================================================
# EXECUCAO PRINCIPAL
# ============================================================

do {

    $opcao = Mostrar-Menu

    switch ($opcao) {

        # ----------------------------------------------------
        # DIAGNOSTICO GERAL
        # ----------------------------------------------------

        "1" {

            Executar-Diagnosis `
                "Diagnosis.ps1" `
                "DIAGNOSTICO GERAL"
        }

        # ----------------------------------------------------
        # RAM
        # ----------------------------------------------------

        "2" {

            Executar-Diagnosis `
                "Diagnosis-RAM.ps1" `
                "DIAGNOSTICO DE RAM"
        }

        # ----------------------------------------------------
        # DISCO
        # ----------------------------------------------------

        "3" {

            Executar-Diagnosis `
                "Diagnosis-Disk.ps1" `
                "DIAGNOSTICO DE DISCO"
        }

        # ----------------------------------------------------
        # REDE
        # ----------------------------------------------------

        "4" {

            Executar-Diagnosis `
                "Diagnosis-Rede.ps1" `
                "DIAGNOSTICO DE REDE"
        }

        # ----------------------------------------------------
        # WINDOWS
        # ----------------------------------------------------

        "5" {

            Executar-Diagnosis `
                "Diagnosis-Windows.ps1" `
                "DIAGNOSTICO DO WINDOWS"
        }

        # ----------------------------------------------------
        # DRIVERS
        # ----------------------------------------------------

        "6" {

            Executar-Diagnosis `
                "Diagnosis-Drivers.ps1" `
                "DIAGNOSTICO DE DRIVERS"
        }

        # ----------------------------------------------------
        # SERVICOS
        # ----------------------------------------------------

        "7" {

            Executar-Diagnosis `
                "Diagnosis-Servicos.ps1" `
                "DIAGNOSTICO DE SERVICOS"
        }

        # ----------------------------------------------------
        # STARTUP
        # ----------------------------------------------------

        "8" {

            Executar-Diagnosis `
                "Diagnosis-Startup.ps1" `
                "DIAGNOSTICO DE INICIALIZACAO"
        }

        # ----------------------------------------------------
        # PROCESSOS
        # ----------------------------------------------------

        "9" {

            Executar-Diagnosis `
                "Diagnosis-Processos.ps1" `
                "DIAGNOSTICO DE PROCESSOS"
        }

	# ----------------------------------------------------
        # CRIAR SUPORTE
        # ----------------------------------------------------

	"10" {

    	     Executar-Diagnosis `
        	"Diagnosis-Suporte.ps1" `
        	"CONFIGURACAO DE CONTA DE SUPORTE"
	}

        # ----------------------------------------------------
        # SAIR
        # ----------------------------------------------------

        "0" {

            Clear-Host

            Write-Host ""
            Write-Host "        ███████╗ ██████╗ ██╗     ██╗   ██╗██████╗ ████████╗" -ForegroundColor Magenta
            Write-Host "        ██╔════╝██╔═══██╗██║     ██║   ██║██╔══██╗╚══██╔══╝" -ForegroundColor Magenta
            Write-Host "        ███████╗██║   ██║██║     ██║   ██║██████╔╝   ██║   " -ForegroundColor Cyan
            Write-Host "        ╚════██║██║   ██║██║     ██║   ██║██╔═══╝    ██║   " -ForegroundColor Cyan
            Write-Host "        ███████║╚██████╔╝███████╗╚██████╔╝██║        ██║   " -ForegroundColor Magenta
            Write-Host "        ╚══════╝ ╚═════╝ ╚══════╝ ╚═════╝ ╚═╝        ╚═╝   " -ForegroundColor Magenta

            Write-Host ""
            Write-Host "        DIAGNOSTIC SESSION TERMINATED" -ForegroundColor Cyan
            Write-Host "        SOLUPT // DIAGNOSIS TOOLKIT" -ForegroundColor DarkCyan
            Write-Host ""
            Write-Host "        Obrigado por utilizar o SOLUPT Diagnosis Toolkit." -ForegroundColor Gray
            Write-Host ""

            Start-Sleep -Seconds 1
        }

        # ----------------------------------------------------
        # OPCAO INVALIDA
        # ----------------------------------------------------

        default {

            Write-Host ""

            Mostrar-Status `
                "ATENCAO" `
                "Opcao invalida."

            Start-Sleep -Milliseconds 900
        }
    }

}
while ($opcao -ne "0")