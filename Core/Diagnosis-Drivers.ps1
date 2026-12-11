# ============================================================
# SOLUPT // DIAGNOSIS TOOLKIT
# DRIVER ANALYSIS & DEVICE MANAGEMENT
# PowerShell 5.1+
# ============================================================

Clear-Host

$ErrorActionPreference = "SilentlyContinue"

# ============================================================
# CONFIGURACAO
# ============================================================

$DiagnosisName = "SoluPT Diagnosis Toolkit"
$DiagnosisVersion = "2.0.0"

# ============================================================
# INTERFACE
# ============================================================

function Mostrar-Banner {

    Write-Host @"
██████╗ ██████╗ ██╗██╗   ██╗███████╗██████╗ ███████╗
██╔══██╗██╔══██╗██║██║   ██║██╔════╝██╔══██╗██╔════╝
██║  ██║██████╔╝██║██║   ██║█████╗  ██████╔╝███████╗
██║  ██║██╔══██╗██║╚██╗ ██╔╝██╔══╝  ██╔══██╗╚════██║
██████╔╝██║  ██║██║ ╚████╔╝ ███████╗██║  ██║███████║
╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═══╝  ╚══════╝╚═╝  ╚═╝╚══════╝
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
# ADMINISTRADOR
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

    Mostrar-Cabecalho "DRIVER MANAGEMENT"

    Write-Host "  [1] " -ForegroundColor Cyan -NoNewline
    Write-Host "Listar drivers instalados" -ForegroundColor Gray

    Write-Host "  [2] " -ForegroundColor Cyan -NoNewline
    Write-Host "Verificar dispositivos com erro" -ForegroundColor Gray

    Write-Host "  [3] " -ForegroundColor Cyan -NoNewline
    Write-Host "Pesquisar dispositivo" -ForegroundColor Gray

    Write-Host "  [4] " -ForegroundColor Cyan -NoNewline
    Write-Host "Abrir Gerenciador de Dispositivos" -ForegroundColor Gray

    Write-Host "  [0] " -ForegroundColor Magenta -NoNewline
    Write-Host "Sair" -ForegroundColor Gray

    Write-Host ""
    Write-Host "────────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta
    Write-Host ""
}

# ============================================================
# LISTAR DRIVERS
# ============================================================

function Listar-Drivers {

    Clear-Host

    Mostrar-Banner

    Mostrar-Cabecalho "DRIVERS INSTALADOS"

    try {

        $drivers = Get-CimInstance Win32_PnPSignedDriver |
            Where-Object {
                $_.DeviceName
            } |
            Select-Object DeviceName,
                Manufacturer,
                DriverVersion,
                DriverDate |
            Sort-Object DeviceName

        if ($drivers) {

            Write-Host ""

            $drivers |
                Format-Table -AutoSize

            Write-Host ""

            Mostrar-Status `
                "OK" `
                "Consulta de drivers concluida."

            Write-Host ""
            Write-Host "Total de dispositivos encontrados : $(@($drivers).Count)" -ForegroundColor DarkCyan

        }
        else {

            Mostrar-Status `
                "ATENCAO" `
                "Nenhum driver foi encontrado."
        }

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Nao foi possivel consultar os drivers."
    }

    Write-Host ""
    Read-Host "Pressione ENTER para continuar"
}

# ============================================================
# DISPOSITIVOS COM ERRO
# ============================================================

function Verificar-DispositivosComErro {

    Clear-Host

    Mostrar-Banner

    Mostrar-Cabecalho "DISPOSITIVOS COM ERRO"

    try {

        $problemas = @(
            Get-CimInstance Win32_PnPEntity |
            Where-Object {
                $_.ConfigManagerErrorCode -ne 0
            }
        )

        if ($problemas.Count -gt 0) {

            Write-Host ""

            foreach ($problema in $problemas) {

                Write-Host "┌────────────────────────────────────────────────────────────" -ForegroundColor Red

                Write-Host "│ DISPOSITIVO : " -ForegroundColor DarkCyan -NoNewline
                Write-Host $problema.Name -ForegroundColor Red

                Write-Host "│ FABRICANTE  : " -ForegroundColor DarkCyan -NoNewline
                Write-Host $problema.Manufacturer -ForegroundColor Gray

                Write-Host "│ STATUS      : " -ForegroundColor DarkCyan -NoNewline
                Write-Host $problema.Status -ForegroundColor Yellow

                Write-Host "│ CODIGO      : " -ForegroundColor DarkCyan -NoNewline
                Write-Host $problema.ConfigManagerErrorCode -ForegroundColor Red

                Write-Host "└────────────────────────────────────────────────────────────" -ForegroundColor Red
                Write-Host ""
            }

            Mostrar-Status `
                "CRITICO" `
                "$($problemas.Count) dispositivo(s) apresentando erro."

        }
        else {

            Mostrar-Status `
                "OK" `
                "Nenhum dispositivo com erro foi encontrado."
        }

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Nao foi possivel consultar os dispositivos."
    }

    Write-Host ""
    Read-Host "Pressione ENTER para continuar"
}

# ============================================================
# PESQUISAR DISPOSITIVO
# ============================================================

function Pesquisar-Dispositivo {

    Clear-Host

    Mostrar-Banner

    Mostrar-Cabecalho "PESQUISA DE DISPOSITIVO"

    $nome = Read-Host "Digite o nome ou parte do dispositivo"

    if ([string]::IsNullOrWhiteSpace($nome)) {

        Mostrar-Status `
            "ATENCAO" `
            "Nenhum termo de pesquisa informado."

        Read-Host "Pressione ENTER para continuar"

        return
    }

    Write-Host ""

    try {

        $resultados = @(
            Get-CimInstance Win32_PnPEntity |
            Where-Object {
                $_.Name -like "*$nome*"
            }
        )

        if ($resultados.Count -gt 0) {

            foreach ($resultado in $resultados) {

                Write-Host "┌────────────────────────────────────────────────────────────" -ForegroundColor DarkCyan

                Write-Host "│ NOME        : " -ForegroundColor DarkCyan -NoNewline
                Write-Host $resultado.Name -ForegroundColor Cyan

                Write-Host "│ FABRICANTE  : " -ForegroundColor DarkCyan -NoNewline
                Write-Host $resultado.Manufacturer -ForegroundColor Gray

                Write-Host "│ STATUS      : " -ForegroundColor DarkCyan -NoNewline
                Write-Host $resultado.Status -ForegroundColor Gray

                Write-Host "│ CODIGO ERRO : " -ForegroundColor DarkCyan -NoNewline

                if ($resultado.ConfigManagerErrorCode -eq 0) {

                    Write-Host "0 - Sem erro" -ForegroundColor Green

                }
                else {

                    Write-Host $resultado.ConfigManagerErrorCode -ForegroundColor Red
                }

                Write-Host "└────────────────────────────────────────────────────────────" -ForegroundColor DarkCyan
                Write-Host ""
            }

            Mostrar-Status `
                "OK" `
                "$($resultados.Count) dispositivo(s) encontrado(s)."

        }
        else {

            Mostrar-Status `
                "ATENCAO" `
                "Nenhum dispositivo encontrado para: $nome"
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
# GERENCIADOR DE DISPOSITIVOS
# ============================================================

function Abrir-Gerenciador {

    try {

        Start-Process "devmgmt.msc"

        Mostrar-Status `
            "OK" `
            "Gerenciador de Dispositivos iniciado."

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Nao foi possivel abrir o Gerenciador de Dispositivos."
    }

    Start-Sleep -Seconds 2
}

# ============================================================
# EXECUCAO
# ============================================================

Solicitar-Administrador

do {

    Mostrar-Menu

    $opcao = Read-Host "  SOLUPT >> Selecione uma opcao"

    switch ($opcao) {

        "1" {

            Listar-Drivers
        }

        "2" {

            Verificar-DispositivosComErro
        }

        "3" {

            Pesquisar-Dispositivo
        }

        "4" {

            Clear-Host

            Mostrar-Banner

            Mostrar-Cabecalho "GERENCIADOR DE DISPOSITIVOS"

            Abrir-Gerenciador

            Write-Host ""
            Read-Host "Pressione ENTER para continuar"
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
            Write-Host "DRIVER MANAGEMENT MODULE" -ForegroundColor DarkCyan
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