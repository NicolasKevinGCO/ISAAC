# ============================================================
# SOLUPT // DIAGNOSIS TOOLKIT
# DISK DIAGNOSTIC MODULE
# STORAGE ANALYSIS & FILE SYSTEM HEALTH
# PowerShell 5.1+
# ============================================================

Clear-Host

$ErrorActionPreference = "SilentlyContinue"

# ============================================================
# CONFIGURACAO
# ============================================================

$ModuloNome    = "SoluPT Disk Diagnostic"
$ModuloVersion = "2.0.0"

$InicioDiagnostico = Get-Date

$Resultados = @()

# ============================================================
# INTERFACE
# ============================================================

function Mostrar-Banner {

    Write-Host @"
  ╔══════════════════════════════════════╗
║                                      ║
║   ██████╗ ██╗███████╗██╗  ██╗      ║
║   ██╔══██╗██║██╔════╝██║ ██╔╝      ║
║   ██║  ██║██║███████╗█████╔╝       ║
║   ██║  ██║██║╚════██║██╔═██╗       ║
║   ██████╔╝██║███████║██║  ██╗      ║
║   ╚═════╝ ╚═╝╚══════╝╚═╝  ╚═╝      ║
║                                      ║
║        STORAGE DIAGNOSTICS           ║
╚══════════════════════════════════════╝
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

    if ($Bytes -le 0) {
        return 0
    }

    return [math]::Round(
        $Bytes / 1GB,
        2
    )
}

# ============================================================
# PRIVILEGIOS
# ============================================================

function Testar-Administrador {

    try {

        $principal = New-Object Security.Principal.WindowsPrincipal(
            [Security.Principal.WindowsIdentity]::GetCurrent()
        )

        return $principal.IsInRole(
            [Security.Principal.WindowsBuiltInRole]::Administrator
        )

    }
    catch {

        return $false
    }
}

# ============================================================
# INICIO
# ============================================================

Mostrar-Banner

# ============================================================
# IDENTIFICACAO
# ============================================================

Mostrar-Cabecalho "STORAGE IDENTIFICATION"

try {

    $computador = Get-CimInstance Win32_ComputerSystem
    $windows    = Get-CimInstance Win32_OperatingSystem

    Write-Host "Host               : $env:COMPUTERNAME"
    Write-Host "Usuario             : $env:USERNAME"
    Write-Host "Sistema             : $($windows.Caption)"
    Write-Host "Versao              : $($windows.Version)"
    Write-Host "Arquitetura         : $($windows.OSArchitecture)"

}
catch {

    Mostrar-Status `
        "ATENCAO" `
        "Nao foi possivel coletar todas as informacoes do sistema."
}

# ============================================================
# DISCOS LOGICOS
# ============================================================

Mostrar-Cabecalho "LOGICAL STORAGE"

try {

    $discos = Get-CimInstance Win32_LogicalDisk `
        -Filter "DriveType=3"

    if (-not $discos) {

        Mostrar-Status `
            "ATENCAO" `
            "Nenhuma unidade local foi detectada."

    }
    else {

        foreach ($disco in $discos) {

            if ($disco.Size -le 0) {
                continue
            }

            $totalGB = Formatar-GB $disco.Size
            $livreGB = Formatar-GB $disco.FreeSpace

            $usadoGB = [math]::Round(
                $totalGB - $livreGB,
                2
            )

            $livrePercentual = [math]::Round(
                ($disco.FreeSpace / $disco.Size) * 100,
                0
            )

            $usadoPercentual = [math]::Round(
                100 - $livrePercentual,
                0
            )

            Write-Host ""
            Write-Host "Drive               : $($disco.DeviceID)"
            Write-Host "Label               : $($disco.VolumeName)"
            Write-Host "File System         : $($disco.FileSystem)"
            Write-Host "Total               : $totalGB GB"
            Write-Host "Used                : $usadoGB GB ($usadoPercentual%)"
            Write-Host "Free                : $livreGB GB ($livrePercentual%)"

            if ($livrePercentual -lt 10) {

                Mostrar-Status `
                    "CRITICO" `
                    "$($disco.DeviceID) possui menos de 10% de espaco livre."

                Adicionar-Resultado `
                    "Disco $($disco.DeviceID)" `
                    "CRITICO" `
                    "$livreGB GB livres / $livrePercentual%" `
                    0
            }

            elseif ($livrePercentual -lt 20) {

                Mostrar-Status `
                    "ATENCAO" `
                    "$($disco.DeviceID) possui pouco espaco disponivel."

                Adicionar-Resultado `
                    "Disco $($disco.DeviceID)" `
                    "ATENCAO" `
                    "$livreGB GB livres / $livrePercentual%" `
                    5
            }

            else {

                Mostrar-Status `
                    "OK" `
                    "$($disco.DeviceID) possui espaco disponivel adequado."

                Adicionar-Resultado `
                    "Disco $($disco.DeviceID)" `
                    "OK" `
                    "$livreGB GB livres / $livrePercentual%" `
                    10
            }
        }
    }

}
catch {

    Mostrar-Status `
        "ATENCAO" `
        "Nao foi possivel analisar as unidades logicas."
}

# ============================================================
# DISCO DO SISTEMA
# ============================================================

Mostrar-Cabecalho "SYSTEM DRIVE"

try {

    $systemDrive = $env:SystemDrive

    $discoSistema = Get-CimInstance Win32_LogicalDisk `
        -Filter "DeviceID='$systemDrive'"

    if ($discoSistema) {

        $totalSistema = Formatar-GB $discoSistema.Size
        $livreSistema = Formatar-GB $discoSistema.FreeSpace

        $percentualSistema = [math]::Round(
            ($discoSistema.FreeSpace / $discoSistema.Size) * 100,
            0
        )

        Write-Host "System Drive        : $systemDrive"
        Write-Host "Total               : $totalSistema GB"
        Write-Host "Free                : $livreSistema GB"
        Write-Host "Free Percentage     : $percentualSistema%"

        if ($percentualSistema -lt 10) {

            Mostrar-Status `
                "CRITICO" `
                "A unidade do sistema esta com espaco criticamente baixo."

        }
        elseif ($percentualSistema -lt 20) {

            Mostrar-Status `
                "ATENCAO" `
                "A unidade do sistema esta com espaco reduzido."

        }
        else {

            Mostrar-Status `
                "OK" `
                "A unidade do sistema possui espaco adequado."
        }

    }

}
catch {

    Mostrar-Status `
        "ATENCAO" `
        "Nao foi possivel identificar a unidade do sistema."
}

# ============================================================
# DISPOSITIVOS FISICOS
# ============================================================

Mostrar-Cabecalho "PHYSICAL STORAGE"

try {

    $discosFisicos = Get-PhysicalDisk

    if ($discosFisicos) {

        foreach ($disco in $discosFisicos) {

            $tamanhoGB = Formatar-GB $disco.Size

            Write-Host ""
            Write-Host "Device              : $($disco.FriendlyName)"
            Write-Host "Serial              : $($disco.SerialNumber)"
            Write-Host "Media Type          : $($disco.MediaType)"
            Write-Host "Bus Type            : $($disco.BusType)"
            Write-Host "Size                : $tamanhoGB GB"
            Write-Host "Health              : $($disco.HealthStatus)"
            Write-Host "Operational         : $($disco.OperationalStatus -join ', ')"

            switch ($disco.HealthStatus) {

                "Healthy" {

                    Mostrar-Status `
                        "OK" `
                        "Windows reportou o disco como saudavel."

                    Adicionar-Resultado `
                        "Storage Health" `
                        "OK" `
                        "$($disco.FriendlyName) - Healthy" `
                        10
                }

                "Warning" {

                    Mostrar-Status `
                        "ATENCAO" `
                        "Windows reportou alerta no estado do disco."

                    Adicionar-Resultado `
                        "Storage Health" `
                        "ATENCAO" `
                        "$($disco.FriendlyName) - Warning" `
                        5
                }

                "Unhealthy" {

                    Mostrar-Status `
                        "CRITICO" `
                        "Windows reportou o disco como nao saudavel."

                    Adicionar-Resultado `
                        "Storage Health" `
                        "CRITICO" `
                        "$($disco.FriendlyName) - Unhealthy" `
                        0
                }

                default {

                    Mostrar-Status `
                        "INFO" `
                        "Estado fisico nao conclusivo: $($disco.HealthStatus)"

                    Adicionar-Resultado `
                        "Storage Health" `
                        "INFO" `
                        "$($disco.FriendlyName) - Estado nao conclusivo" `
                        10
                }
            }
        }
    }
    else {

        Mostrar-Status `
            "INFO" `
            "Nenhum disco fisico foi retornado pelo Windows."
    }

}
catch {

    Mostrar-Status `
        "INFO" `
        "Get-PhysicalDisk nao esta disponivel neste equipamento."
}

# ============================================================
# VOLUMES / PARTICOES
# ============================================================

Mostrar-Cabecalho "VOLUMES"

try {

    $volumes = Get-Volume

    if ($volumes) {

        foreach ($volume in $volumes) {

            if (
                [string]::IsNullOrWhiteSpace($volume.DriveLetter) -and
                [string]::IsNullOrWhiteSpace($volume.FileSystemLabel)
            ) {
                continue
            }

            $tamanhoVolume = Formatar-GB $volume.Size
            $livreVolume   = Formatar-GB $volume.SizeRemaining

            Write-Host ""
            Write-Host "Drive               : $($volume.DriveLetter)"
            Write-Host "Label               : $($volume.FileSystemLabel)"
            Write-Host "File System         : $($volume.FileSystem)"
            Write-Host "Health              : $($volume.HealthStatus)"
            Write-Host "Size                : $tamanhoVolume GB"
            Write-Host "Free                : $livreVolume GB"

        }
    }

}
catch {

    Mostrar-Status `
        "INFO" `
        "Consulta de volumes nao disponivel neste equipamento."
}

# ============================================================
# ESPACO TEMPORARIO
# ============================================================

Mostrar-Cabecalho "TEMPORARY STORAGE"

try {

    $tempPaths = @(
        $env:TEMP
        $env:WINDIR + "\Temp"
    )

    $tempTotalBytes = 0

    foreach ($tempPath in $tempPaths) {

        if (Test-Path $tempPath) {

            try {

                $tamanhoTemp = (
                    Get-ChildItem `
                        -Path $tempPath `
                        -File `
                        -Recurse `
                        -Force `
                        -ErrorAction SilentlyContinue |
                    Measure-Object -Property Length -Sum
                ).Sum

                if ($null -eq $tamanhoTemp) {
                    $tamanhoTemp = 0
                }

                $tempTotalBytes += $tamanhoTemp

                Write-Host ""
                Write-Host "Path                : $tempPath"
                Write-Host "Size                : $(Formatar-GB $tamanhoTemp) GB"

            }
            catch {

                Write-Host ""
                Write-Host "Path                : $tempPath"
                Write-Host "Size                : Nao calculado"
            }
        }
    }

    $tempTotalGB = Formatar-GB $tempTotalBytes

    Write-Host ""
    Write-Host "Total Temp          : $tempTotalGB GB"

    if ($tempTotalGB -ge 10) {

        Mostrar-Status `
            "ATENCAO" `
            "Arquivos temporarios ocupam uma quantidade elevada de espaco."

        Adicionar-Resultado `
            "Temporary Storage" `
            "ATENCAO" `
            "$tempTotalGB GB em arquivos temporarios" `
            5
    }
    else {

        Mostrar-Status `
            "OK" `
            "Uso de armazenamento temporario dentro do esperado."

        Adicionar-Resultado `
            "Temporary Storage" `
            "OK" `
            "$tempTotalGB GB em arquivos temporarios" `
            10
    }

}
catch {

    Mostrar-Status `
        "INFO" `
        "Nao foi possivel calcular o tamanho dos arquivos temporarios."
}

# ============================================================
# RECYCLE BIN
# ============================================================

Mostrar-Cabecalho "RECYCLE BIN"

try {

    $recycleBin = Get-ChildItem `
        -Path 'C:\$Recycle.Bin' `
        -Force `
        -Recurse `
        -File `
        -ErrorAction SilentlyContinue

    if ($recycleBin) {

        $recycleSize = (
            $recycleBin |
            Measure-Object -Property Length -Sum
        ).Sum

        $recycleGB = Formatar-GB $recycleSize

        Write-Host "Recycle Bin Size    : $recycleGB GB"

        if ($recycleGB -ge 5) {

            Mostrar-Status `
                "ATENCAO" `
                "Lixeira possui grande quantidade de dados."

            Adicionar-Resultado `
                "Recycle Bin" `
                "ATENCAO" `
                "$recycleGB GB ocupados" `
                5
        }
        else {

            Mostrar-Status `
                "OK" `
                "Lixeira dentro do tamanho esperado."

            Adicionar-Resultado `
                "Recycle Bin" `
                "OK" `
                "$recycleGB GB ocupados" `
                10
        }

    }
    else {

        Write-Host "Recycle Bin Size    : 0 GB"

        Mostrar-Status `
            "OK" `
            "Nenhum dado relevante encontrado na lixeira."
    }

}
catch {

    Mostrar-Status `
        "INFO" `
        "Nao foi possivel consultar a lixeira."
}

# ============================================================
# CHKDSK
# ============================================================

Mostrar-Cabecalho "FILE SYSTEM INTEGRITY"

Write-Host ""
Write-Host "CHKDSK permite verificar a integridade do sistema de arquivos."
Write-Host ""

Write-Host "  [1] Executar CHKDSK /SCAN na unidade do sistema" -ForegroundColor Cyan
Write-Host "  [2] Cancelar" -ForegroundColor Gray
Write-Host ""

$opcao = Read-Host "Selecione uma opcao"

if ($opcao -eq "1") {

    $administrador = Testar-Administrador

    if ($administrador) {

        Write-Host ""
        Mostrar-Status `
            "INFO" `
            "Iniciando verificacao do sistema de arquivos."

        Write-Host ""

        chkdsk "$env:SystemDrive" /scan

        Write-Host ""

        Mostrar-Status `
            "OK" `
            "CHKDSK finalizado."

    }
    else {

        Write-Host ""

        Mostrar-Status `
            "ATENCAO" `
            "O CHKDSK requer privilegios administrativos."

        Write-Host ""
        Write-Host "Solicitando elevacao de privilegios..." -ForegroundColor Cyan

        try {

            $argumentos = "-NoProfile -Command `"chkdsk $env:SystemDrive /scan; Write-Host ''; Read-Host 'Pressione ENTER para fechar'`""

            Start-Process `
                powershell.exe `
                -Verb RunAs `
                -ArgumentList $argumentos

        }
        catch {

            Mostrar-Status `
                "CRITICO" `
                "Nao foi possivel iniciar o PowerShell elevado."
        }
    }

}
else {

    Mostrar-Status `
        "INFO" `
        "CHKDSK nao executado."
}

# ============================================================
# RESUMO
# ============================================================

Mostrar-Cabecalho "DISK DIAGNOSTIC SUMMARY"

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
Write-Host "║                  STORAGE DIAGNOSTIC SUMMARY               ║" -ForegroundColor Magenta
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
# CRITICAL FINDINGS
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
# WARNING FINDINGS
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

            "Disco*" {

                Write-Host "Acao    : Liberar espaco, avaliar arquivos grandes e verificar necessidade de expansao." -ForegroundColor Cyan
            }

            "Storage Health*" {

                Write-Host "Acao    : Realizar backup imediato e investigar a saude do dispositivo de armazenamento." -ForegroundColor Cyan
            }

            "Temporary Storage*" {

                Write-Host "Acao    : Avaliar limpeza de arquivos temporarios." -ForegroundColor Cyan
            }

            "Recycle Bin*" {

                Write-Host "Acao    : Avaliar limpeza da lixeira." -ForegroundColor Cyan
            }

            default {

                Write-Host "Acao    : Realizar analise tecnica do armazenamento." -ForegroundColor Cyan
            }
        }
    }
}

# ============================================================
# HEALTH INDEX
# ============================================================

$totalPontos = $Resultados.Count * 10

$pontosObtidos = (
    $Resultados |
    Measure-Object -Property Pontuacao -Sum
).Sum

if ($null -eq $pontosObtidos) {
    $pontosObtidos = 0
}

if ($totalPontos -gt 0) {

    $saude = [math]::Round(
        ($pontosObtidos / $totalPontos) * 100,
        0
    )

}
else {

    $saude = 100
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
Write-Host "║                  STORAGE HEALTH INDEX                     ║" -ForegroundColor Cyan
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

    Write-Host "RESULTADO: ARMAZENAMENTO NECESSITA ATENCAO IMEDIATA" -ForegroundColor Red

}
elseif ($alertas.Count -gt 0) {

    Write-Host "RESULTADO: ATENCAO RECOMENDADA NO ARMAZENAMENTO" -ForegroundColor Yellow

}
else {

    Write-Host "RESULTADO: ARMAZENAMENTO SAUDAVEL" -ForegroundColor Green
}

# ============================================================
# TEMPO DE EXECUCAO
# ============================================================

$FimDiagnostico = Get-Date

$TempoDiagnostico = $FimDiagnostico - $InicioDiagnostico

Write-Host ""
Write-Host "SCAN TIME : $($TempoDiagnostico.Minutes)m $($TempoDiagnostico.Seconds)s" -ForegroundColor DarkCyan

# ============================================================
# FINAL
# ============================================================

Write-Host ""
Write-Host "┌────────────────────────────────────────────────────────────┐" -ForegroundColor DarkCyan
Write-Host "│ " -ForegroundColor DarkCyan -NoNewline
Write-Host "DIAGNOSTIC SESSION TERMINATED" -ForegroundColor Cyan -NoNewline
Write-Host "                          │" -ForegroundColor DarkCyan

Write-Host "│ " -ForegroundColor DarkCyan -NoNewline
Write-Host "SOLUPT // DISK DIAGNOSTIC" -ForegroundColor Magenta -NoNewline
Write-Host "                              │" -ForegroundColor DarkCyan

Write-Host "│ " -ForegroundColor DarkCyan -NoNewline
Write-Host "VERSION: $ModuloVersion" -ForegroundColor Gray -NoNewline
Write-Host "                                      │" -ForegroundColor DarkCyan

Write-Host "└────────────────────────────────────────────────────────────┘" -ForegroundColor DarkCyan

Write-Host ""

Read-Host "Pressione ENTER para fechar"