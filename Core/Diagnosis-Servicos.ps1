# ============================================================
# SOLUPT // DIAGNOSIS TOOLKIT
# WINDOWS SERVICES & SERVICE HEALTH MONITORING
# PowerShell 5.1+
# ============================================================

Clear-Host

$ErrorActionPreference = "SilentlyContinue"

# ============================================================
# CONFIGURACAO
# ============================================================

$NomeModulo = "SERVICES"
$VersaoModulo = "2.0"

# ============================================================
# INTERFACE
# ============================================================

function Mostrar-Banner {

    Write-Host @"
███████╗███████╗██████╗ ██╗   ██╗██╗ ██████╗███████╗███████╗
██╔════╝██╔════╝██╔══██╗██║   ██║██║██╔════╝██╔════╝██╔════╝
███████╗█████╗  ██████╔╝██║   ██║██║██║     █████╗  ███████╗
╚════██║██╔══╝  ██╔══██╗╚██╗ ██╔╝██║██║     ██╔══╝  ╚════██║
███████║███████╗██║  ██║ ╚████╔╝ ██║╚██████╗███████╗███████║
╚══════╝╚══════╝╚═╝  ╚═╝  ╚═══╝  ╚═╝ ╚═════╝╚══════╝╚══════╝
"@ -ForegroundColor Cyan
    Write-Host "        WINDOWS SERVICES ANALYSIS & MONITORING" -ForegroundColor Cyan
Write-Host "        ISAAC // SERVICES DIAGNOSTICS :: ONLINE" -ForegroundColor DarkCyanWrite-Host "        WINDOWS SERVICES ANALYSIS & MONITORING" -ForegroundColor Cyan
Write-Host "        ISAAC // SERVICES DIAGNOSTICS :: ONLINE" -ForegroundColor DarkCyan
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
    Write-Host "$Titulo" -ForegroundColor Cyan -NoNewline

    $espacos = 58 - $Titulo.Length

    if ($espacos -lt 1) {
        $espacos = 1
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

function Mostrar-Menu {

    Write-Host ""
    Write-Host "  ┌──────────────────────────────────────────────────────────┐" -ForegroundColor DarkMagenta
    Write-Host "  │                  SERVICES CONTROL PANEL                  │" -ForegroundColor Magenta
    Write-Host "  ├──────────────────────────────────────────────────────────┤" -ForegroundColor DarkMagenta
    Write-Host "  │                                                          │" -ForegroundColor DarkMagenta
    Write-Host "  │  [1]  Monitorar servicos importantes                     │" -ForegroundColor Cyan
    Write-Host "  │  [2]  Pesquisar servico                                  │" -ForegroundColor Cyan
    Write-Host "  │  [3]  Iniciar servico                                    │" -ForegroundColor Cyan
    Write-Host "  │  [4]  Parar servico                                      │" -ForegroundColor Cyan
    Write-Host "  │  [5]  Reiniciar servico                                  │" -ForegroundColor Cyan
    Write-Host "  │  [6]  Listar servicos parados                            │" -ForegroundColor Cyan
    Write-Host "  │  [7]  Detectar automaticos parados                       │" -ForegroundColor Cyan
    Write-Host "  │  [8]  Resumo de saude dos servicos                      │" -ForegroundColor Cyan
    Write-Host "  │                                                          │" -ForegroundColor DarkMagenta
    Write-Host "  │  [0]  Encerrar modulo                                    │" -ForegroundColor Yellow
    Write-Host "  │                                                          │" -ForegroundColor DarkMagenta
    Write-Host "  └──────────────────────────────────────────────────────────┘" -ForegroundColor DarkMagenta
    Write-Host ""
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
        Mostrar-Status `
            "INFO" `
            "Solicitando permissao do Windows..."

        Start-Process powershell.exe `
            -Verb RunAs `
            -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""

        exit
    }
}

# ============================================================
# SERVICOS IMPORTANTES
# ============================================================

$servicosImportantes = @(
    "wuauserv",
    "bits",
    "Dnscache",
    "Dhcp",
    "Spooler",
    "WinDefend",
    "LanmanWorkstation",
    "LanmanServer"
)

# ============================================================
# FUNCAO - MOSTRAR SERVICO
# ============================================================

function Mostrar-Servico {

    param(
        [string]$Nome
    )

    $servico = Get-Service -Name $Nome

    if (-not $servico) {

        Mostrar-Status `
            "ATENCAO" `
            "Servico '$Nome' nao encontrado."

        return
    }

    Write-Host ""
    Write-Host "  ┌──────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta
    Write-Host "  │ $($servico.DisplayName)" -ForegroundColor Magenta
    Write-Host "  └──────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta

    Write-Host ""
    Write-Host "  Nome       : " -ForegroundColor DarkCyan -NoNewline
    Write-Host $servico.Name

    Write-Host "  Status     : " -ForegroundColor DarkCyan -NoNewline

    if ($servico.Status -eq "Running") {
        Write-Host "RUNNING" -ForegroundColor Green
    }
    else {
        Write-Host $servico.Status -ForegroundColor Yellow
    }

    Write-Host "  Inicializa : " -ForegroundColor DarkCyan -NoNewline
    Write-Host $servico.StartType

    Write-Host ""

    if ($servico.Status -eq "Running") {

        Mostrar-Status `
            "OK" `
            "Servico em execucao."
    }

    elseif ($servico.StartType -eq "Automatic") {

        Mostrar-Status `
            "CRITICO" `
            "Servico automatico esta parado."
    }

    else {

        Mostrar-Status `
            "INFO" `
            "Servico nao esta configurado para iniciar automaticamente."
    }
}

# ============================================================
# PESQUISAR SERVICO
# ============================================================

function Pesquisar-Servico {

    Clear-Host

    Mostrar-Banner
    Mostrar-Cabecalho "SERVICE SEARCH"

    $pesquisa = Read-Host "  Nome ou parte do nome"

    if ([string]::IsNullOrWhiteSpace($pesquisa)) {

        Mostrar-Status `
            "ATENCAO" `
            "Nenhum termo informado."

        return
    }

    $resultado = Get-Service |
        Where-Object {
            $_.Name -like "*$pesquisa*" -or
            $_.DisplayName -like "*$pesquisa*"
        } |
        Sort-Object DisplayName

    if (-not $resultado) {

        Mostrar-Status `
            "ATENCAO" `
            "Nenhum servico encontrado."

        return
    }

    Write-Host ""
    Write-Host "  RESULTADOS ENCONTRADOS: $($resultado.Count)" -ForegroundColor Cyan
    Write-Host ""

    foreach ($servico in $resultado) {

        Write-Host "  ┌──────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta
        Write-Host "  │ $($servico.DisplayName)" -ForegroundColor Magenta
        Write-Host "  ├──────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta

        Write-Host "  │ Nome   : $($servico.Name)"

        if ($servico.Status -eq "Running") {
            Write-Host "  │ Status : " -NoNewline
            Write-Host "RUNNING" -ForegroundColor Green
        }
        else {
            Write-Host "  │ Status : " -NoNewline
            Write-Host $servico.Status -ForegroundColor Yellow
        }

        Write-Host "  │ Inicio : $($servico.StartType)"
        Write-Host "  └──────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta
        Write-Host ""
    }
}

# ============================================================
# ALTERAR SERVICO
# ============================================================

function Iniciar-Servico {

    Clear-Host

    Mostrar-Banner
    Mostrar-Cabecalho "START SERVICE"

    $nome = Read-Host "  Nome do servico"

    if ([string]::IsNullOrWhiteSpace($nome)) {
        Mostrar-Status "ATENCAO" "Nome do servico nao informado."
        return
    }

    Solicitar-Administrador

    $servico = Get-Service -Name $nome

    if (-not $servico) {

        Mostrar-Status `
            "ATENCAO" `
            "Servico '$nome' nao encontrado."

        return
    }

    if ($servico.Status -eq "Running") {

        Mostrar-Status `
            "INFO" `
            "O servico ja esta em execucao."

        return
    }

    try {

        Start-Service -Name $nome -ErrorAction Stop

        Start-Sleep -Milliseconds 500

        $servicoAtualizado = Get-Service -Name $nome

        if ($servicoAtualizado.Status -eq "Running") {

            Mostrar-Status `
                "OK" `
                "Servico iniciado com sucesso."
        }
        else {

            Mostrar-Status `
                "ATENCAO" `
                "O comando foi executado, mas o servico nao iniciou."
        }

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Nao foi possivel iniciar o servico."

        Write-Host ""
        Write-Host "  Detalhes: $($_.Exception.Message)" -ForegroundColor DarkGray
    }
}

function Parar-Servico {

    Clear-Host

    Mostrar-Banner
    Mostrar-Cabecalho "STOP SERVICE"

    $nome = Read-Host "  Nome do servico"

    if ([string]::IsNullOrWhiteSpace($nome)) {
        Mostrar-Status "ATENCAO" "Nome do servico nao informado."
        return
    }

    Solicitar-Administrador

    $servico = Get-Service -Name $nome

    if (-not $servico) {

        Mostrar-Status `
            "ATENCAO" `
            "Servico '$nome' nao encontrado."

        return
    }

    if ($servico.Status -eq "Stopped") {

        Mostrar-Status `
            "INFO" `
            "O servico ja esta parado."

        return
    }

    Write-Host ""

    try {

        Stop-Service -Name $nome -Force -ErrorAction Stop

        Start-Sleep -Milliseconds 500

        $servicoAtualizado = Get-Service -Name $nome

        if ($servicoAtualizado.Status -eq "Stopped") {

            Mostrar-Status `
                "OK" `
                "Servico parado com sucesso."
        }
        else {

            Mostrar-Status `
                "ATENCAO" `
                "O comando foi executado, mas o servico ainda esta ativo."
        }

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Nao foi possivel parar o servico."

        Write-Host ""
        Write-Host "  Detalhes: $($_.Exception.Message)" -ForegroundColor DarkGray
    }
}

function Reiniciar-Servico {

    Clear-Host

    Mostrar-Banner
    Mostrar-Cabecalho "RESTART SERVICE"

    $nome = Read-Host "  Nome do servico"

    if ([string]::IsNullOrWhiteSpace($nome)) {
        Mostrar-Status "ATENCAO" "Nome do servico nao informado."
        return
    }

    Solicitar-Administrador

    $servico = Get-Service -Name $nome

    if (-not $servico) {

        Mostrar-Status `
            "ATENCAO" `
            "Servico '$nome' nao encontrado."

        return
    }

    Write-Host ""

    try {

        Restart-Service -Name $nome -Force -ErrorAction Stop

        Start-Sleep -Milliseconds 700

        $servicoAtualizado = Get-Service -Name $nome

        if ($servicoAtualizado.Status -eq "Running") {

            Mostrar-Status `
                "OK" `
                "Servico reiniciado com sucesso."
        }
        else {

            Mostrar-Status `
                "ATENCAO" `
                "O servico foi reiniciado, mas nao esta em execucao."
        }

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Nao foi possivel reiniciar o servico."

        Write-Host ""
        Write-Host "  Detalhes: $($_.Exception.Message)" -ForegroundColor DarkGray
    }
}

# ============================================================
# MONITORAMENTO DOS SERVICOS IMPORTANTES
# ============================================================

function Monitorar-ServicosImportantes {

    Clear-Host

    Mostrar-Banner
    Mostrar-Cabecalho "IMPORTANT SERVICES"

    $total = 0
    $online = 0
    $alertas = 0
    $criticos = 0

    foreach ($nome in $servicosImportantes) {

        $servico = Get-Service -Name $nome

        if (-not $servico) {

            Write-Host ""
            Mostrar-Status `
                "ATENCAO" `
                "Servico '$nome' nao encontrado."

            continue
        }

        $total++

        Write-Host ""
        Write-Host "  $($servico.DisplayName)" -ForegroundColor Magenta
        Write-Host "  ------------------------------------------------------------" -ForegroundColor DarkMagenta

        Write-Host "  Nome       : $($servico.Name)"

        Write-Host "  Status     : " -NoNewline

        if ($servico.Status -eq "Running") {

            Write-Host "RUNNING" -ForegroundColor Green

            $online++
        }
        else {

            Write-Host $servico.Status -ForegroundColor Red
        }

        Write-Host "  Inicializa : $($servico.StartType)"

        if ($servico.Status -eq "Running") {

            Mostrar-Status `
                "OK" `
                "Servico operacional."
        }

        elseif ($servico.StartType -eq "Automatic") {

            Mostrar-Status `
                "CRITICO" `
                "Servico automatico parado."

            $criticos++
        }

        else {

            Mostrar-Status `
                "ATENCAO" `
                "Servico nao esta em execucao."

            $alertas++
        }
    }

    Write-Host ""
    Mostrar-Cabecalho "SERVICE HEALTH SUMMARY"

    $percentual = 0

    if ($total -gt 0) {

        $percentual = [math]::Round(
            ($online / $total) * 100,
            0
        )
    }

    Write-Host "  Servicos analisados : $total"
    Write-Host "  Em execucao         : $online"
    Write-Host "  Alertas              : $alertas"
    Write-Host "  Criticos             : $criticos"
    Write-Host "  Saude geral          : $percentual%"
    Write-Host ""

    if ($criticos -gt 0) {

        Mostrar-Status `
            "CRITICO" `
            "Existem servicos automaticos parados."
    }

    elseif ($alertas -gt 0) {

        Mostrar-Status `
            "ATENCAO" `
            "Existem servicos fora do estado esperado."
    }

    else {

        Mostrar-Status `
            "OK" `
            "Todos os servicos monitorados estao operacionais."
    }
}

# ============================================================
# SERVICOS PARADOS
# ============================================================

function Listar-ServicosParados {

    Clear-Host

    Mostrar-Banner
    Mostrar-Cabecalho "STOPPED SERVICES"

    $parados = @(
        Get-Service |
            Where-Object {
                $_.Status -eq "Stopped"
            } |
            Sort-Object DisplayName
    )

    if ($parados.Count -eq 0) {

        Mostrar-Status `
            "OK" `
            "Nenhum servico parado encontrado."

        return
    }

    Write-Host "  SERVICOS PARADOS: $($parados.Count)" -ForegroundColor Yellow
    Write-Host ""

    foreach ($servico in $parados) {

        Write-Host ("  {0,-45} {1,-12}" -f `
            $servico.DisplayName,
            $servico.StartType)
    }

    Write-Host ""
    Mostrar-Status `
        "INFO" `
        "Lista concluida."
}

# ============================================================
# SERVICOS AUTOMATICOS PARADOS
# ============================================================

function Listar-AutomaticosParados {

    Clear-Host

    Mostrar-Banner
    Mostrar-Cabecalho "AUTOMATIC SERVICES OFFLINE"

    $automaticos = @(
        Get-Service |
            Where-Object {
                $_.StartType -eq "Automatic" -and
                $_.Status -eq "Stopped"
            } |
            Sort-Object DisplayName
    )

    if ($automaticos.Count -eq 0) {

        Mostrar-Status `
            "OK" `
            "Nenhum servico automatico parado encontrado."

        return
    }

    Write-Host "  ATENCAO: $($automaticos.Count) SERVICOS AUTOMATICOS PARADOS" -ForegroundColor Yellow
    Write-Host ""

    foreach ($servico in $automaticos) {

        Write-Host "  ┌──────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta
        Write-Host "  │ $($servico.DisplayName)" -ForegroundColor Yellow
        Write-Host "  ├──────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta
        Write-Host "  │ Nome   : $($servico.Name)"
        Write-Host "  │ Status : " -NoNewline
        Write-Host "STOPPED" -ForegroundColor Red
        Write-Host "  │ Inicio : AUTOMATIC"
        Write-Host "  └──────────────────────────────────────────────────────────" -ForegroundColor DarkMagenta
        Write-Host ""
    }

    Mostrar-Status `
        "ATENCAO" `
        "Existem servicos automaticos que nao estao em execucao."
}

# ============================================================
# RESUMO GERAL
# ============================================================

function Mostrar-Resumo {

    Clear-Host

    Mostrar-Banner
    Mostrar-Cabecalho "SYSTEM SERVICES OVERVIEW"

    $servicos = @(Get-Service)

    $total = $servicos.Count

    $running = @(
        $servicos |
            Where-Object {
                $_.Status -eq "Running"
            }
    ).Count

    $stopped = @(
        $servicos |
            Where-Object {
                $_.Status -eq "Stopped"
            }
    ).Count

    $automaticosParados = @(
        $servicos |
            Where-Object {
                $_.StartType -eq "Automatic" -and
                $_.Status -eq "Stopped"
            }
    ).Count

    $percentual = 0

    if ($total -gt 0) {

        $percentual = [math]::Round(
            ($running / $total) * 100,
            0
        )
    }

    Write-Host "  TOTAL DE SERVICOS      : $total"
    Write-Host "  EM EXECUCAO            : " -NoNewline
    Write-Host $running -ForegroundColor Green

    Write-Host "  PARADOS                : " -NoNewline
    Write-Host $stopped -ForegroundColor Yellow

    Write-Host "  AUTOMATICOS PARADOS    : " -NoNewline
    Write-Host $automaticosParados -ForegroundColor Red

    Write-Host "  SERVICOS ONLINE        : $percentual%"
    Write-Host ""

    if ($automaticosParados -gt 0) {

        Mostrar-Status `
            "CRITICO" `
            "Foram detectados servicos automaticos parados."
    }

    elseif ($stopped -gt 0) {

        Mostrar-Status `
            "ATENCAO" `
            "Existem servicos parados no sistema."
    }

    else {

        Mostrar-Status `
            "OK" `
            "Estado geral dos servicos normal."
    }

    Write-Host ""
    Mostrar-Status `
        "INFO" `
        "Monitoramento concluido."
}

# ============================================================
# INICIALIZACAO
# ============================================================

Mostrar-Banner

if (Testar-Administrador) {

    Mostrar-Status `
        "OK" `
        "Sessao executando com privilegios administrativos."

}
else {

    Mostrar-Status `
        "INFO" `
        "Sessao atual sem privilegios administrativos."
}

Write-Host ""

Read-Host "Pressione ENTER para abrir o painel"

# ============================================================
# MENU PRINCIPAL
# ============================================================

do {

    Clear-Host

    Mostrar-Banner
    Mostrar-Menu

    $opcao = Read-Host "  SOLUPT // Escolha uma opcao"

    switch ($opcao) {

        "1" {

            Monitorar-ServicosImportantes

            Write-Host ""
            Read-Host "Pressione ENTER para continuar"
        }

        "2" {

            Pesquisar-Servico

            Write-Host ""
            Read-Host "Pressione ENTER para continuar"
        }

        "3" {

            Iniciar-Servico

            Write-Host ""
            Read-Host "Pressione ENTER para continuar"
        }

        "4" {

            Parar-Servico

            Write-Host ""
            Read-Host "Pressione ENTER para continuar"
        }

        "5" {

            Reiniciar-Servico

            Write-Host ""
            Read-Host "Pressione ENTER para continuar"
        }

        "6" {

            Listar-ServicosParados

            Write-Host ""
            Read-Host "Pressione ENTER para continuar"
        }

        "7" {

            Listar-AutomaticosParados

            Write-Host ""
            Read-Host "Pressione ENTER para continuar"
        }

        "8" {

            Mostrar-Resumo

            Write-Host ""
            Read-Host "Pressione ENTER para continuar"
        }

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

}
while ($opcao -ne "0")

# ============================================================
# FINAL
# ============================================================

Clear-Host

Write-Host ""
Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor DarkCyan
Write-Host "║ " -ForegroundColor DarkCyan -NoNewline
Write-Host "SERVICES DIAGNOSTIC SESSION TERMINATED" -ForegroundColor Cyan -NoNewline
Write-Host "           ║" -ForegroundColor DarkCyan
Write-Host "║ " -ForegroundColor DarkCyan -NoNewline
Write-Host "SOLUPT // DIAGNOSIS TOOLKIT" -ForegroundColor Magenta -NoNewline
Write-Host "                           ║" -ForegroundColor DarkCyan
Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor DarkCyan

Write-Host ""