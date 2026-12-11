# ============================================================
# SOLUPT // DIAGNOSIS TOOLKIT
# WINDOWS REPAIR & SYSTEM MAINTENANCE
# PowerShell 5.1+
# ============================================================

Clear-Host

$ErrorActionPreference = "Continue"

# ============================================================
# CONFIGURACAO
# ============================================================

$DiagnosisName    = "SOLUPT // WINDOWS TOOLS"
$DiagnosisVersion = "2.0"

# ============================================================
# INTERFACE
# ============================================================

function Mostrar-Banner {

    Write-Host @"
██╗    ██╗██╗███╗   ██╗██████╗  ██████╗ ██╗    ██╗███████╗
██║    ██║██║████╗  ██║██╔══██╗██╔═══██╗██║    ██║██╔════╝
██║ █╗ ██║██║██╔██╗ ██║██║  ██║██║   ██║██║ █╗ ██║███████╗
██║███╗██║██║██║╚██╗██║██║  ██║██║   ██║██║███╗██║╚════██║
╚███╔███╔╝██║██║ ╚████║██████╔╝╚██████╔╝╚███╔███╔╝███████║
 ╚══╝╚══╝ ╚═╝╚═╝  ╚═══╝╚═════╝  ╚═════╝  ╚══╝╚══╝ ╚══════╝
"@ -ForegroundColor Cyan
    Write-Host "        WINDOWS SYSTEM ANALYSIS" -ForegroundColor Cyan
Write-Host "        ISAAC // WINDOWS DIAGNOSTICS :: ONLINE" -ForegroundColor DarkCyan
    Write-Host "        --------------------------------------------------------" -ForegroundColor DarkMagenta
    Write-Host ""
}

function Mostrar-Titulo {

    param(
        [string]$Texto
    )

    Write-Host ""
    Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor DarkCyan
    Write-Host "║ " -ForegroundColor DarkCyan -NoNewline
    Write-Host $Texto -ForegroundColor Cyan -NoNewline

    $espacos = 58 - $Texto.Length

    if ($espacos -lt 0) {
        $espacos = 0
    }

    Write-Host (" " * $espacos) -NoNewline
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

function Pausar {

    Write-Host ""
    Read-Host "Pressione ENTER para continuar"
}

# ============================================================
# IDENTIFICACAO
# ============================================================

function Mostrar-Identificacao {

    try {

        $windows = Get-CimInstance Win32_OperatingSystem

        Write-Host "HOST        : " -ForegroundColor DarkCyan -NoNewline
        Write-Host $env:COMPUTERNAME

        Write-Host "USUARIO     : " -ForegroundColor DarkCyan -NoNewline
        Write-Host $env:USERNAME

        Write-Host "SISTEMA     : " -ForegroundColor DarkCyan -NoNewline
        Write-Host $windows.Caption

        Write-Host "ARQUITETURA : " -ForegroundColor DarkCyan -NoNewline
        Write-Host $windows.OSArchitecture

    }
    catch {

        Mostrar-Status `
            "ATENCAO" `
            "Nao foi possivel obter informacoes do sistema."
    }
}

# ============================================================
# ADMINISTRADOR
# ============================================================

function Testar-Administrador {

    $identidade = [Security.Principal.WindowsIdentity]::GetCurrent()

    $principal = New-Object Security.Principal.WindowsPrincipal($identidade)

    return $principal.IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator
    )
}

function Solicitar-Administrador {

    if (-not (Testar-Administrador)) {

        Write-Host ""

        Mostrar-Status `
            "ATENCAO" `
            "Esta operacao requer privilegios administrativos."

        Write-Host ""
        Write-Host "Solicitando permissao do Windows..." -ForegroundColor Cyan
        Write-Host ""

        Start-Process powershell.exe `
            -Verb RunAs `
            -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""

        exit
    }
}

# ============================================================
# CONFIRMACAO
# ============================================================

function Confirmar-Operacao {

    param(
        [string]$Mensagem
    )

    Write-Host ""
    Write-Host "⚠ " -ForegroundColor Yellow -NoNewline
    Write-Host $Mensagem -ForegroundColor Yellow
    Write-Host ""

    $resposta = Read-Host "Deseja continuar? [S/N]"

    return ($resposta -match "^[Ss]$")
}

# ============================================================
# EXECUCAO DE COMANDO
# ============================================================

function Executar-Comando {

    param(
        [string]$Nome,
        [scriptblock]$Comando
    )

    Mostrar-Titulo $Nome

    Write-Host "Iniciando operacao..." -ForegroundColor Cyan
    Write-Host ""

    $inicio = Get-Date

    try {

        & $Comando

        $codigo = $LASTEXITCODE

        $fim = Get-Date

        $tempo = [math]::Round(
            ($fim - $inicio).TotalSeconds,
            1
        )

        Write-Host ""
        Write-Host "------------------------------------------------------------" `
            -ForegroundColor DarkMagenta

        Write-Host "Tempo de execucao : $tempo segundos"

        if ($codigo -eq 0 -or $null -eq $codigo) {

            Mostrar-Status `
                "OK" `
                "Operacao concluida."

        }
        else {

            Mostrar-Status `
                "ATENCAO" `
                "Comando finalizado com codigo de retorno $codigo."
        }

    }
    catch {

        Write-Host ""

        Mostrar-Status `
            "CRITICO" `
            "Ocorreu um erro durante a execucao."

        Write-Host ""
        Write-Host $_.Exception.Message -ForegroundColor Red
    }
}

# ============================================================
# WINDOWS UPDATE
# ============================================================

function Reiniciar-WindowsUpdate {

    Mostrar-Titulo "WINDOWS UPDATE SERVICE RESET"

    Write-Host "Esta operacao ira reiniciar os servicos:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  • Windows Update (wuauserv)"
    Write-Host "  • Background Intelligent Transfer Service (BITS)"
    Write-Host ""

    if (-not (Confirmar-Operacao `
        "Os servicos do Windows Update serao parados e iniciados novamente.")) {

        Mostrar-Status `
            "INFO" `
            "Operacao cancelada pelo usuario."

        return
    }

    Write-Host ""

    try {

        Write-Host "Parando Windows Update..." -ForegroundColor Cyan

        Stop-Service `
            -Name "wuauserv" `
            -Force `
            -ErrorAction Stop

        Mostrar-Status `
            "OK" `
            "Windows Update parado."

    }
    catch {

        Mostrar-Status `
            "ATENCAO" `
            "Nao foi possivel parar o Windows Update."
    }

    try {

        Write-Host ""
        Write-Host "Parando BITS..." -ForegroundColor Cyan

        Stop-Service `
            -Name "bits" `
            -Force `
            -ErrorAction Stop

        Mostrar-Status `
            "OK" `
            "BITS parado."

    }
    catch {

        Mostrar-Status `
            "ATENCAO" `
            "Nao foi possivel parar o BITS."
    }

    Write-Host ""
    Write-Host "Iniciando BITS..." -ForegroundColor Cyan

    try {

        Start-Service `
            -Name "bits" `
            -ErrorAction Stop

        Mostrar-Status `
            "OK" `
            "BITS iniciado."

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Nao foi possivel iniciar o BITS."
    }

    Write-Host ""
    Write-Host "Iniciando Windows Update..." -ForegroundColor Cyan

    try {

        Start-Service `
            -Name "wuauserv" `
            -ErrorAction Stop

        Mostrar-Status `
            "OK" `
            "Windows Update iniciado."

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Nao foi possivel iniciar o Windows Update."
    }
}

# ============================================================
# SFC
# ============================================================

function Executar-SFC {

    Executar-Comando `
        -Nome "SYSTEM FILE CHECKER // SFC /SCANNOW" `
        -Comando {

            sfc /scannow
        }
}

# ============================================================
# DISM CHECKHEALTH
# ============================================================

function Executar-DISMCheckHealth {

    Executar-Comando `
        -Nome "DISM // CHECKHEALTH" `
        -Comando {

            DISM /Online /Cleanup-Image /CheckHealth
        }
}

# ============================================================
# DISM SCANHEALTH
# ============================================================

function Executar-DISMScanHealth {

    Executar-Comando `
        -Nome "DISM // SCANHEALTH" `
        -Comando {

            DISM /Online /Cleanup-Image /ScanHealth
        }
}

# ============================================================
# DISM RESTOREHEALTH
# ============================================================

function Executar-DISMRestoreHealth {

    Executar-Comando `
        -Nome "DISM // RESTOREHEALTH" `
        -Comando {

            DISM /Online /Cleanup-Image /RestoreHealth
        }
}

# ============================================================
# CHKDSK
# ============================================================

function Executar-CHKDSK {

    Mostrar-Titulo "CHKDSK // SYSTEM DRIVE SCAN"

    Write-Host "Unidade alvo : C:" -ForegroundColor Cyan
    Write-Host "Modo         : Scan online" -ForegroundColor Cyan
    Write-Host ""

    if (-not (Confirmar-Operacao `
        "O CHKDSK sera executado na unidade C:.")) {

        Mostrar-Status `
            "INFO" `
            "Operacao cancelada pelo usuario."

        return
    }

    Executar-Comando `
        -Nome "CHKDSK /SCAN" `
        -Comando {

            chkdsk C: /scan
        }
}

# ============================================================
# SFC + DISM
# ============================================================

function Executar-ReparoCompleto {

    Mostrar-Titulo "SYSTEM REPAIR // SFC + DISM"

    Write-Host "Sequencia programada:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  [01] SFC /SCANNOW"
    Write-Host "  [02] DISM /RESTOREHEALTH"
    Write-Host "  [03] SFC /SCANNOW FINAL"
    Write-Host ""

    if (-not (Confirmar-Operacao `
        "Esta rotina pode levar varios minutos para concluir.")) {

        Mostrar-Status `
            "INFO" `
            "Operacao cancelada pelo usuario."

        return
    }

    # --------------------------------------------------------
    # SFC INICIAL
    # --------------------------------------------------------

    Executar-Comando `
        -Nome "01 // SFC /SCANNOW" `
        -Comando {

            sfc /scannow
        }

    # --------------------------------------------------------
    # DISM
    # --------------------------------------------------------

    Executar-Comando `
        -Nome "02 // DISM RESTOREHEALTH" `
        -Comando {

            DISM /Online /Cleanup-Image /RestoreHealth
        }

    # --------------------------------------------------------
    # SFC FINAL
    # --------------------------------------------------------

    Executar-Comando `
        -Nome "03 // SFC FINAL" `
        -Comando {

            sfc /scannow
        }
}

# ============================================================
# MENU PRINCIPAL
# ============================================================

do {

    Clear-Host

    Mostrar-Banner
    Mostrar-Identificacao

    Mostrar-Titulo "WINDOWS REPAIR CONTROL CENTER"

    Write-Host "  [1] " -ForegroundColor Magenta -NoNewline
    Write-Host "SFC /SCANNOW"

    Write-Host "  [2] " -ForegroundColor Magenta -NoNewline
    Write-Host "DISM CHECKHEALTH"

    Write-Host "  [3] " -ForegroundColor Magenta -NoNewline
    Write-Host "DISM SCANHEALTH"

    Write-Host "  [4] " -ForegroundColor Magenta -NoNewline
    Write-Host "DISM RESTOREHEALTH"

    Write-Host "  [5] " -ForegroundColor Magenta -NoNewline
    Write-Host "CHKDSK /SCAN"

    Write-Host "  [6] " -ForegroundColor Magenta -NoNewline
    Write-Host "Reiniciar Windows Update"

    Write-Host "  [7] " -ForegroundColor Magenta -NoNewline
    Write-Host "SFC + DISM // REPARO COMPLETO"

    Write-Host "  [0] " -ForegroundColor Red -NoNewline
    Write-Host "Sair"

    Write-Host ""

    $opcao = Read-Host "SELECIONE UMA OPCAO"

    switch ($opcao) {

        # ====================================================
        # SFC
        # ====================================================

        "1" {

            Solicitar-Administrador

            Clear-Host
            Mostrar-Banner
            Mostrar-Identificacao

            Executar-SFC

            Pausar
        }

        # ====================================================
        # DISM CHECK
        # ====================================================

        "2" {

            Solicitar-Administrador

            Clear-Host
            Mostrar-Banner
            Mostrar-Identificacao

            Executar-DISMCheckHealth

            Pausar
        }

        # ====================================================
        # DISM SCAN
        # ====================================================

        "3" {

            Solicitar-Administrador

            Clear-Host
            Mostrar-Banner
            Mostrar-Identificacao

            Executar-DISMScanHealth

            Pausar
        }

        # ====================================================
        # DISM RESTORE
        # ====================================================

        "4" {

            Solicitar-Administrador

            Clear-Host
            Mostrar-Banner
            Mostrar-Identificacao

            Executar-DISMRestoreHealth

            Pausar
        }

        # ====================================================
        # CHKDSK
        # ====================================================

        "5" {

            Solicitar-Administrador

            Clear-Host
            Mostrar-Banner
            Mostrar-Identificacao

            Executar-CHKDSK

            Pausar
        }

        # ====================================================
        # WINDOWS UPDATE
        # ====================================================

        "6" {

            Solicitar-Administrador

            Clear-Host
            Mostrar-Banner
            Mostrar-Identificacao

            Reiniciar-WindowsUpdate

            Pausar
        }

        # ====================================================
        # REPARO COMPLETO
        # ====================================================

        "7" {

            Solicitar-Administrador

            Clear-Host
            Mostrar-Banner
            Mostrar-Identificacao

            Executar-ReparoCompleto

            Pausar
        }

        # ====================================================
        # SAIR
        # ====================================================

        "0" {

            break
        }

        default {

            Mostrar-Status `
                "ATENCAO" `
                "Opcao invalida."

            Start-Sleep -Seconds 1
        }
    }

} while ($opcao -ne "0")

# ============================================================
# FINAL
# ============================================================

Clear-Host

Write-Host ""
Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor DarkCyan
Write-Host "║ " -ForegroundColor DarkCyan -NoNewline
Write-Host "WINDOWS TOOLS SESSION TERMINATED" -ForegroundColor Cyan -NoNewline
Write-Host "                    ║" -ForegroundColor DarkCyan
Write-Host "║ " -ForegroundColor DarkCyan -NoNewline
Write-Host "SOLUPT // DIAGNOSIS TOOLKIT" -ForegroundColor Magenta -NoNewline
Write-Host "                           ║" -ForegroundColor DarkCyan
Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor DarkCyan

Write-Host ""

Read-Host "Pressione ENTER para fechar"