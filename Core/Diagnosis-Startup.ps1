# ============================================================
# SOLUPT // DIAGNOSIS TOOLKIT
# WINDOWS STARTUP ANALYSIS & BOOT MONITORING
# PowerShell 5.1+
# ============================================================

Clear-Host

$ErrorActionPreference = "SilentlyContinue"

# ============================================================
# CONFIGURACAO
# ============================================================

$DiagnosisName    = "SOLUPT // STARTUP DIAGNOSTIC"
$DiagnosisVersion = "2.0"

# ============================================================
# INTERFACE
# ============================================================

function Mostrar-Banner {

    Write-Host @"
███████╗████████╗ █████╗ ██████╗ ████████╗██╗   ██╗██████╗ 
██╔════╝╚══██╔══╝██╔══██╗██╔══██╗╚══██╔══╝██║   ██║██╔══██╗
███████╗   ██║   ███████║██████╔╝   ██║   ██║   ██║██████╔╝
╚════██║   ██║   ██╔══██║██╔══██╗   ██║   ██║   ██║██╔═══╝ 
███████║   ██║   ██║  ██║██║  ██║   ██║   ╚██████╔╝██║     
╚══════╝   ╚═╝   ╚═╝  ╚═╝╚═╝  ╚═╝   ╚═╝    ╚═════╝ ╚═╝     
"@ -ForegroundColor Cyan
    Write-Host "        STARTUP PROGRAMS ANALYSIS & MONITORING" -ForegroundColor Cyan
Write-Host "        ISAAC // STARTUP DIAGNOSTICS :: ONLINE" -ForegroundColor DarkCyan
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
            "Esta operacao pode exigir privilegios administrativos."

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
# IDENTIFICACAO DO SISTEMA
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
# REGISTROS DE INICIALIZACAO
# ============================================================

function Obter-ItensInicializacao {

    $locais = @(
        @{
            Nome = "USUARIO ATUAL"
            Caminho = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
        },
        @{
            Nome = "SISTEMA 64-BIT"
            Caminho = "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run"
        },
        @{
            Nome = "SISTEMA 32-BIT"
            Caminho = "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run"
        }
    )

    $resultado = @()

    foreach ($local in $locais) {

        if (Test-Path $local.Caminho) {

            $itens = Get-ItemProperty $local.Caminho

            foreach ($item in $itens.PSObject.Properties) {

                if ($item.Name -notmatch "^PS") {

                    $resultado += [PSCustomObject]@{
                        Origem  = $local.Nome
                        Programa = $item.Name
                        Comando = [string]$item.Value
                    }
                }
            }
        }
    }

    return $resultado
}

# ============================================================
# LISTAR PROGRAMAS DE INICIALIZACAO
# ============================================================

function Mostrar-Inicializacao {

    Mostrar-Titulo "PROGRAMAS DE INICIALIZACAO"

    $itens = Obter-ItensInicializacao

    if (-not $itens -or $itens.Count -eq 0) {

        Mostrar-Status `
            "OK" `
            "Nenhum programa de inicializacao encontrado."

        return
    }

    Write-Host "Total de entradas encontradas: $($itens.Count)" -ForegroundColor Cyan
    Write-Host ""

    foreach ($grupo in ($itens | Group-Object Origem)) {

        Write-Host ""
        Write-Host "┌─ $($grupo.Name)" -ForegroundColor Magenta

        foreach ($item in $grupo.Group) {

            Write-Host ""
            Write-Host "  Programa : " -ForegroundColor DarkCyan -NoNewline
            Write-Host $item.Programa -ForegroundColor White

            Write-Host "  Comando  : " -ForegroundColor DarkCyan -NoNewline

            $comando = $item.Comando

            if ($comando.Length -gt 90) {

                Write-Host $comando.Substring(0,90) -ForegroundColor Gray
                Write-Host "             ..." -ForegroundColor DarkGray
            }
            else {

                Write-Host $comando -ForegroundColor Gray
            }

            # Analise simples de caminhos suspeitos
            if (
                $comando -match "\\Temp\\" -or
                $comando -match "\\AppData\\Local\\Temp\\" -or
                $comando -match "\.vbs" -or
                $comando -match "\.js"
            ) {

                Mostrar-Status `
                    "ATENCAO" `
                    "Entrada utiliza caminho ou script que merece verificacao."
            }
        }
    }
}

# ============================================================
# PASTA STARTUP
# ============================================================

function Mostrar-PastaStartup {

    Mostrar-Titulo "PASTA STARTUP"

    $startup = [Environment]::GetFolderPath("Startup")

    Write-Host "CAMINHO:" -ForegroundColor Cyan
    Write-Host $startup -ForegroundColor Gray
    Write-Host ""

    if (-not (Test-Path $startup)) {

        Mostrar-Status `
            "ATENCAO" `
            "Pasta Startup nao encontrada."

        return
    }

    $itens = Get-ChildItem $startup -Force

    if (-not $itens -or $itens.Count -eq 0) {

        Mostrar-Status `
            "OK" `
            "Nenhum item encontrado na pasta Startup."

        return
    }

    Write-Host "ITENS ENCONTRADOS: $($itens.Count)" -ForegroundColor Cyan
    Write-Host ""

    foreach ($item in $itens) {

        Write-Host "┌─ $($item.Name)" -ForegroundColor Magenta
        Write-Host "│  Tipo : $($item.Extension)" -ForegroundColor DarkCyan
        Write-Host "│  Caminho:" -ForegroundColor DarkCyan
        Write-Host "│  $($item.FullName)" -ForegroundColor Gray
        Write-Host "└────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta
        Write-Host ""
    }
}

# ============================================================
# GERENCIADOR DE TAREFAS
# ============================================================

function Abrir-GerenciadorTarefas {

    Write-Host ""
    Write-Host "Abrindo Gerenciador de Tarefas..." -ForegroundColor Cyan

    try {

        Start-Process "taskmgr.exe"

        Mostrar-Status `
            "OK" `
            "Gerenciador de Tarefas iniciado."

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Nao foi possivel abrir o Gerenciador de Tarefas."
    }
}

# ============================================================
# ANALISE RESUMIDA
# ============================================================

function Mostrar-ResumoInicializacao {

    Mostrar-Titulo "RESUMO DA INICIALIZACAO"

    $itensRegistro = Obter-ItensInicializacao

    $startup = [Environment]::GetFolderPath("Startup")

    if (Test-Path $startup) {

        $itensStartup = Get-ChildItem $startup -Force
    }
    else {

        $itensStartup = @()
    }

    $totalRegistro = if ($itensRegistro) {
        $itensRegistro.Count
    }
    else {
        0
    }

    $totalStartup = if ($itensStartup) {
        $itensStartup.Count
    }
    else {
        0
    }

    Write-Host ""
    Write-Host "REGISTRO WINDOWS" -ForegroundColor Magenta
    Write-Host "  Entradas : $totalRegistro"

    Write-Host ""
    Write-Host "PASTA STARTUP" -ForegroundColor Magenta
    Write-Host "  Itens    : $totalStartup"

    Write-Host ""

    if (($totalRegistro + $totalStartup) -gt 15) {

        Mostrar-Status `
            "ATENCAO" `
            "Quantidade elevada de itens de inicializacao."

    }
    else {

        Mostrar-Status `
            "OK" `
            "Quantidade de itens dentro de uma faixa normal."
    }
}

# ============================================================
# MENU
# ============================================================

do {

    Clear-Host

    Mostrar-Banner
    Mostrar-Identificacao

    Write-Host ""

    Mostrar-Titulo "STARTUP CONTROL CENTER"

    Write-Host "  [1] " -ForegroundColor Magenta -NoNewline
    Write-Host "Listar programas de inicializacao"

    Write-Host "  [2] " -ForegroundColor Magenta -NoNewline
    Write-Host "Ver pasta Startup"

    Write-Host "  [3] " -ForegroundColor Magenta -NoNewline
    Write-Host "Abrir Gerenciador de Tarefas"

    Write-Host "  [4] " -ForegroundColor Magenta -NoNewline
    Write-Host "Resumo da inicializacao"

    Write-Host "  [0] " -ForegroundColor Red -NoNewline
    Write-Host "Sair"

    Write-Host ""

    $opcao = Read-Host "SELECIONE UMA OPCAO"

    switch ($opcao) {

        # ====================================================
        # LISTAR PROGRAMAS
        # ====================================================

        "1" {

            Clear-Host

            Mostrar-Banner
            Mostrar-Identificacao

            Mostrar-Inicializacao

            Pausar
        }

        # ====================================================
        # PASTA STARTUP
        # ====================================================

        "2" {

            Clear-Host

            Mostrar-Banner
            Mostrar-Identificacao

            Mostrar-PastaStartup

            Pausar
        }

        # ====================================================
        # GERENCIADOR DE TAREFAS
        # ====================================================

        "3" {

            Clear-Host

            Mostrar-Banner

            Mostrar-Titulo "GERENCIADOR DE TAREFAS"

            Abrir-GerenciadorTarefas

            Pausar
        }

        # ====================================================
        # RESUMO
        # ====================================================

        "4" {

            Clear-Host

            Mostrar-Banner
            Mostrar-Identificacao

            Mostrar-ResumoInicializacao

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
Write-Host "STARTUP DIAGNOSTIC SESSION TERMINATED" -ForegroundColor Cyan -NoNewline
Write-Host "               ║" -ForegroundColor DarkCyan
Write-Host "║ " -ForegroundColor DarkCyan -NoNewline
Write-Host "SOLUPT // DIAGNOSIS TOOLKIT" -ForegroundColor Magenta -NoNewline
Write-Host "                           ║" -ForegroundColor DarkCyan
Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor DarkCyan
Write-Host ""

Read-Host "Pressione ENTER para fechar"