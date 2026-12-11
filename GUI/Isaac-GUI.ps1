# ============================================================
# ISAAC // GUI CONTROLLER & AUTOMATION WORKBENCH
# PowerShell 5.1+ (WPF + Async Runspace)
# ============================================================

# Garante execução em STA (obrigatório para WPF)
if ([System.Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    Start-Process powershell.exe -ArgumentList "-NoProfile -STA -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit
}

$ErrorActionPreference = "SilentlyContinue"

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$GuiDir     = Split-Path -Parent $MyInvocation.MyCommand.Path
$RootDir    = Split-Path -Parent $GuiDir
$EnginePath = Join-Path $RootDir "Core\Engine\IsaacEngine.ps1"
$ReportPath = Join-Path $RootDir "Core\Engine\IsaacReports.ps1"
$XamlPath   = Join-Path $GuiDir "MainWindow.xaml"

. $EnginePath
. $ReportPath

$ReportsDir = Ensure-IsaacReportDir -BaseDir $RootDir

# Carrega XAML em UTF-8
[string]$xamlText = [System.IO.File]::ReadAllText($XamlPath, [System.Text.Encoding]::UTF8)
[xml]$xamlXml = $xamlText
$reader = New-Object System.Xml.XmlNodeReader $xamlXml
$Window = [Windows.Markup.XamlReader]::Load($reader)

# Mapeia todos os controles nomeados automaticamente
$UI = @{}
$xamlXml.SelectNodes("//*[@*[contains(name(), 'Name')]]") | ForEach-Object {
    $name = $_.GetAttribute("Name", "http://schemas.microsoft.com/winfx/2006/xaml")
    if (-not $name) { $name = $_.GetAttribute("Name") }
    if ($name) {
        $ctrl = $Window.FindName($name)
        if ($ctrl) { $UI[$name] = $ctrl }
    }
}

# ============================================================
# ESTADO GLOBAL SINCRONIZADO
# ============================================================
$Script:State = [hashtable]::Synchronized(@{
    Busy           = $false
    Progress       = 0
    StatusText     = "Pronto para diagnóstico"
    Logs           = [System.Collections.Queue]::Synchronized((New-Object System.Collections.Queue))
    PendingUI      = [System.Collections.Queue]::Synchronized((New-Object System.Collections.Queue))
    LastDiag       = $null
    LastSys        = $null
    ProcessesCache = @()
    ServicesCache  = @()
    WorkflowItems  = New-Object System.Collections.ObjectModel.ObservableCollection[object]
    ActiveWorker   = $null
})

$UI.GridWorkflowLog.ItemsSource = $Script:State.WorkflowItems

function Write-GuiLog {
    param([string]$Message)
    $ts = Get-Date -Format "HH:mm:ss"
    $Script:State.Logs.Enqueue("[$ts] $Message")
}

function Set-NavActive {
    param([string]$ActiveKey)

    $views = @{
        "Dashboard"  = $UI.ViewDashboard
        "Rotinas"    = $UI.ViewRotinas
        "Hardware"   = $UI.ViewHardware
        "Disco"      = $UI.ViewDisco
        "Rede"       = $UI.ViewRede
        "Processos"  = $UI.ViewProcessos
        "Servicos"   = $UI.ViewServicos
        "Reparo"     = $UI.ViewReparo
    }
    $navs = @{
        "Dashboard"  = $UI.NavDashboard
        "Rotinas"    = $UI.NavRotinas
        "Hardware"   = $UI.NavHardware
        "Disco"      = $UI.NavDisco
        "Rede"       = $UI.NavRede
        "Processos"  = $UI.NavProcessos
        "Servicos"   = $UI.NavServicos
        "Reparo"     = $UI.NavReparo
    }

    foreach ($k in $views.Keys) {
        if ($k -eq $ActiveKey) {
            $views[$k].Visibility = [System.Windows.Visibility]::Visible
            $navs[$k].Background  = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#1D2B4D")
            $navs[$k].Foreground  = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#00E5FF")
        } else {
            $views[$k].Visibility = [System.Windows.Visibility]::Collapsed
            $navs[$k].Background  = [System.Windows.Media.Brushes]::Transparent
            $navs[$k].Foreground  = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#94A3B8")
        }
    }
}

$UI.NavDashboard.Add_Click({ Set-NavActive "Dashboard" })
$UI.NavRotinas.Add_Click({ Set-NavActive "Rotinas" })
$UI.NavHardware.Add_Click({ Set-NavActive "Hardware" })
$UI.NavDisco.Add_Click({ Set-NavActive "Disco" })
$UI.NavRede.Add_Click({ Set-NavActive "Rede" })
$UI.NavProcessos.Add_Click({ Set-NavActive "Processos" })
$UI.NavServicos.Add_Click({ Set-NavActive "Servicos" })
$UI.NavReparo.Add_Click({ Set-NavActive "Reparo" })
Set-NavActive "Dashboard"

# ============================================================
# EXECUTOR ASSÍNCRONO (RUNSPACE)
# ============================================================
function Start-IsaacBackgroundTask {
    param(
        [string]$Title,
        [hashtable]$Params = @{},
        [scriptblock]$WorkScript
    )

    if ($Script:State.Busy) {
        [System.Windows.MessageBox]::Show("Já existe uma tarefa em execução. Aguarde a conclusão.", "ISAAC", "OK", "Information") | Out-Null
        return
    }

    $Script:State.Busy = $true
    $Script:State.Progress = 5
    $Script:State.StatusText = $Title
    Write-GuiLog "Iniciando: $Title"

    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = "MTA"
    $rs.ThreadOptions  = "ReuseThread"
    $rs.Open()

    $ps = [powershell]::Create()
    $ps.Runspace = $rs

    $wrapper = {
        param($State, $EnginePath, $ReportPath, $ReportsDir, $Params, $WorkCode)
        try {
            . $EnginePath
            . $ReportPath
            $sb = [scriptblock]::Create($WorkCode)
            & $sb $State $Params $ReportsDir
        } catch {
            $ts = Get-Date -Format "HH:mm:ss"
            $State.Logs.Enqueue("[$ts] [ERRO] $($_.Exception.Message)")
        } finally {
            $State.Busy = $false
            $State.Progress = 100
            $State.StatusText = "Concluído"
            $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "TaskFinished"; Data = $null })
        }
    }

    [void]$ps.AddScript($wrapper)
    [void]$ps.AddArgument($Script:State)
    [void]$ps.AddArgument($EnginePath)
    [void]$ps.AddArgument($ReportPath)
    [void]$ps.AddArgument($ReportsDir)
    [void]$ps.AddArgument($Params)
    [void]$ps.AddArgument($WorkScript.ToString())

    $handle = $ps.BeginInvoke()
    $Script:State.ActiveWorker = @{ PowerShell = $ps; Runspace = $rs; Handle = $handle }
}

# ============================================================
# ATUALIZADORES DE INTERFACE
# ============================================================
function Update-SystemViews {
    param($Sys)
    $Script:State.LastSys = $Sys

    $UI.TxtHostBadge.Text = "HOST: $($Sys.Host) | USER: $($Sys.Usuario)"
    if ($Sys.IsAdmin) {
        $UI.TxtAdminBadge.Text = "PERMISSÃO: ADMINISTRADOR"
        $UI.TxtAdminBadge.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#34D399")
    } else {
        $UI.TxtAdminBadge.Text = "PERMISSÃO: PADRÃO (Alguns reparos requerem Admin)"
        $UI.TxtAdminBadge.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#FBBF24")
    }

    $UI.TxtCardCpu.Text = "$($Sys.CpuUsoPct)%"
    $UI.TxtCardBat.Text = if ($Sys.Bateria.Detectada) { "$($Sys.Bateria.Carga)%" } else { "Desktop/AC" }

    $UI.TxtSysSummary.Text = @(
        "Equipamento : $($Sys.Fabricante) $($Sys.Modelo)  |  Serial: $($Sys.Serial)"
        "Sistema     : $($Sys.SO) ($($Sys.Arquitetura) - Build $($Sys.BuildSO))"
        "Firmware    : $($Sys.ModoFirmware)  |  Secure Boot: $($Sys.SecureBoot)  |  TPM: $($Sys.TPM.Resumo)"
        "Processador : $($Sys.CpuNome) ($($Sys.CpuNucleos)C/$($Sys.CpuThreads)T)"
        "Uptime      : $($Sys.UptimeTexto) (Último boot: $($Sys.UltimoBoot))"
    ) -join "`n"

    $UI.TxtHwDetails.Text = @(
        "Computador  : $($Sys.Host) ($($Sys.Fabricante) $($Sys.Modelo)) | S/N: $($Sys.Serial)"
        "Placa-mãe   : $($Sys.PlacaMae) (Ver: $($Sys.PlacaMaeVer))"
        "BIOS        : $($Sys.BiosFabricante) $($Sys.BiosVersao) | Data: $($Sys.BiosData)"
        "Boot/Seg.   : $($Sys.ModoFirmware) | Secure Boot: $($Sys.SecureBoot) | TPM: $($Sys.TPM.Resumo)"
        "CPU         : $($Sys.CpuNome)"
        "              Núcleos: $($Sys.CpuNucleos) | Threads: $($Sys.CpuThreads) | Clock: $($Sys.CpuClockAtual)/$($Sys.CpuClockMax) MHz | Uso: $($Sys.CpuUsoPct)%"
        "Windows     : $($Sys.SO) v$($Sys.VersaoSO) (Build $($Sys.BuildSO)) | Instalado: $($Sys.DataInstalacao)"
        "Bateria     : $($Sys.Bateria.Estado)" + $(if ($Sys.Bateria.Detectada) { " ($($Sys.Bateria.Carga)%)" } else { "" })
    ) -join "`n"
}

function Update-RamViews {
    param($Ram)
    $UI.TxtCardRam.Text = "$($Ram.UsoPct)%"
    $UI.GridRamModules.ItemsSource = $Ram.Modulos
    $UI.GridRamEvents.ItemsSource  = $Ram.Eventos
}

function Update-DiskViews {
    param($Disk)
    $sysDrive = $Disk.Unidades | Where-Object { $_.Unidade -eq $env:SystemDrive } | Select-Object -First 1
    if ($sysDrive) {
        $UI.TxtCardDisk.Text = "$($sysDrive.LivrePct)% livre"
    }
    $UI.GridLogicalDisks.ItemsSource  = $Disk.Unidades
    $UI.GridPhysicalDisks.ItemsSource = $Disk.DiscosFisicos
    $UI.TxtTempSize.Text    = if ($null -ne $Disk.TempGB) { "$($Disk.TempGB) GB" } else { "-- GB" }
    $UI.TxtRecycleSize.Text = if ($null -ne $Disk.LixeiraGB) { "$($Disk.LixeiraGB) GB" } else { "-- GB" }
}

function Update-NetworkViews {
    param($Net)
    $UI.TxtCardNet.Text    = $Net.StatusFinal
    $UI.TxtNetVerdict.Text = "[$($Net.StatusFinal)] $($Net.Diagnostico)"
    $UI.TxtNetGateway.Text = "$($Net.Gateway.Gateway)`n$($Net.Gateway.MediaMs) ms ($($Net.Gateway.PerdaPct)% perda)"
    $UI.TxtNetInternet.Text= "$($Net.Internet.MediaMs) ms`n$($Net.Internet.PerdaPct)% perda"
    $UI.TxtNetDns.Text     = "$($Net.DNS.Status)`n$($Net.DNS.MediaMs) ms"
    $UI.TxtNetJitter.Text  = "$($Net.Jitter.Status)`n$($Net.Jitter.JitterMs) ms"
    $UI.TxtNetHttps.Text   = "$($Net.HTTPS.Status)`nHTTP $($Net.HTTPS.Codigo) ($($Net.HTTPS.TempoMs) ms)"
    $UI.GridNetAdapters.ItemsSource = $Net.Rede.Adaptadores
    $UI.GridNetRoute.ItemsSource    = $Net.Rota
}

function Update-DashboardFull {
    param($Diag)
    $Script:State.LastDiag = $Diag

    $conv = New-Object System.Windows.Media.BrushConverter
    $scoreColor = if ($Diag.HealthScore -ge 85 -and $Diag.ContagemCrit -eq 0) { "#10B981" } elseif ($Diag.HealthScore -ge 60 -and $Diag.ContagemCrit -eq 0) { "#F59E0B" } else { "#EF4444" }

    $UI.TxtHealthScore.Text       = "$($Diag.HealthScore) / 100"
    $UI.TxtHealthScore.Foreground = $conv.ConvertFromString($scoreColor)
    $UI.TxtHealthStatus.Text      = $Diag.HealthStatus
    $UI.TxtHealthStatus.Foreground= $conv.ConvertFromString($scoreColor)
    $UI.TxtVeredito.Text          = $Diag.Veredito
    $UI.TxtCountOk.Text           = "OK: $($Diag.ContagemOK)"
    $UI.TxtCountWarn.Text         = "WARN: $($Diag.ContagemWarn)"
    $UI.TxtCountCrit.Text         = "CRIT: $($Diag.ContagemCrit)"
    $UI.TxtScanTime.Text          = "Executado em $($Diag.ExecutadoEm) ($($Diag.DuracaoSegundos)s)"
    $UI.GridFindings.ItemsSource  = $Diag.Findings

    Update-SystemViews  $Diag.Sistema
    Update-RamViews     $Diag.RAM
    Update-DiskViews    $Diag.Disco
    Update-NetworkViews $Diag.Rede

    $UI.GridStartup.ItemsSource = $Diag.Startup.Itens
    $Script:State.ServicesCache = $Diag.Servicos.Importantes
    $UI.GridServices.ItemsSource = $Diag.Servicos.Importantes
    $UI.TxtDriverSummary.Text    = "DRIVERS & DISPOSITIVOS (Erros: $($Diag.Drivers.TotalErros) | Assinados: $($Diag.Drivers.TotalDrivers))"
    $UI.GridDriversErrors.ItemsSource = $Diag.Drivers.ComErro
    $UI.GridDriversAll.ItemsSource    = $Diag.Drivers.Drivers
}

function Apply-ProcessFilter {
    $q = $UI.TxtProcFilter.Text.Trim()
    $items = $Script:State.ProcessesCache
    if ($q) {
        $items = @($items | Where-Object { $_.Nome -like "*$q*" -or "$($_.PID)" -eq $q })
    }
    $UI.GridProcesses.ItemsSource = $items
}

function Apply-ServiceFilter {
    $q = $UI.TxtSvcFilter.Text.Trim()
    $items = $Script:State.ServicesCache
    if ($q) {
        $items = @($items | Where-Object { $_.Nome -like "*$q*" -or $_.DisplayName -like "*$q*" })
    }
    $UI.GridServices.ItemsSource = $items
}

# ============================================================
# TIMER DE SINCRONIZAÇÃO UI (120ms)
# ============================================================
$Timer = New-Object System.Windows.Threading.DispatcherTimer
$Timer.Interval = [TimeSpan]::FromMilliseconds(120)
$Timer.Add_Tick({
    $logAdded = $false
    while ($Script:State.Logs.Count -gt 0) {
        $line = $Script:State.Logs.Dequeue()
        $UI.TxtLogConsole.AppendText("$line`r`n")
        $logAdded = $true
    }
    if ($logAdded) {
        $UI.TxtLogConsole.ScrollToEnd()
    }

    $UI.ProgressGlobal.Value = $Script:State.Progress
    $UI.TxtProgressPct.Text  = "$($Script:State.Progress)%"
    $UI.TxtStatusBar.Text    = $Script:State.StatusText

    $UI.BtnRunFullDiag.IsEnabled = (-not $Script:State.Busy)
    $UI.BtnRunWorkflow.IsEnabled = (-not $Script:State.Busy)

    while ($Script:State.PendingUI.Count -gt 0) {
        $msg = $Script:State.PendingUI.Dequeue()
        switch ($msg.Type) {
            "FullDiag"      { Update-DashboardFull $msg.Data }
            "SystemOnly"    { Update-SystemViews $msg.Data.Sys; Update-RamViews $msg.Data.Ram }
            "DiskOnly"      { Update-DiskViews $msg.Data }
            "NetOnly"       { Update-NetworkViews $msg.Data }
            "ProcsStartup"  {
                $Script:State.ProcessesCache = $msg.Data.Procs.Todos
                Apply-ProcessFilter
                $UI.GridStartup.ItemsSource = $msg.Data.Startup.Itens
            }
            "Services"      {
                $Script:State.ServicesCache = $msg.Data
                Apply-ServiceFilter
            }
            "Drivers"       {
                $UI.TxtDriverSummary.Text = "DRIVERS & DISPOSITIVOS (Erros: $($msg.Data.TotalErros) | Assinados: $($msg.Data.TotalDrivers))"
                $UI.GridDriversErrors.ItemsSource = $msg.Data.ComErro
                $UI.GridDriversAll.ItemsSource    = $msg.Data.Drivers
            }
            "WorkflowReset" { $Script:State.WorkflowItems.Clear() }
            "WorkflowStep"  { $Script:State.WorkflowItems.Add($msg.Data) }
            "MessageBox"    { [System.Windows.MessageBox]::Show($msg.Data.Text, $msg.Data.Title, "OK", $msg.Data.Icon) | Out-Null }
            "TaskFinished"  {
                if ($Script:State.ActiveWorker) {
                    try {
                        $Script:State.ActiveWorker.PowerShell.EndInvoke($Script:State.ActiveWorker.Handle)
                        $Script:State.ActiveWorker.PowerShell.Dispose()
                        $Script:State.ActiveWorker.Runspace.Close()
                        $Script:State.ActiveWorker.Runspace.Dispose()
                    } catch {}
                    $Script:State.ActiveWorker = $null
                }
            }
        }
    }
})
$Timer.Start()

# ============================================================
# EVENTOS - DIAGNÓSTICO COMPLETO & EXPORTAÇÃO
# ============================================================
$UI.BtnRunFullDiag.Add_Click({
    Start-IsaacBackgroundTask -Title "Executando Diagnóstico Completo..." -WorkScript {
        param($State, $Params, $ReportsDir)
        $diag = Invoke-IsaacFullDiagnosis -OnProgress {
            param($pct, $etapa)
            $State.Progress = $pct
            $State.StatusText = $etapa
            $ts = Get-Date -Format "HH:mm:ss"
            $State.Logs.Enqueue("[$ts] [$pct%] $etapa")
        }
        $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "FullDiag"; Data = $diag })
        $ts = Get-Date -Format "HH:mm:ss"
        $State.Logs.Enqueue("[$ts] Diagnóstico completo concluído: Health Score $($diag.HealthScore)/100 ($($diag.Veredito))")
    }
})

$UI.BtnExportHtml.Add_Click({
    if (-not $Script:State.LastDiag) {
        [System.Windows.MessageBox]::Show("Execute primeiro o Diagnóstico Completo (1-Clique) para gerar o relatório.", "ISAAC", "OK", "Warning") | Out-Null
        return
    }
    $path = Export-IsaacHtmlReport -Diagnostico $Script:State.LastDiag -OutputDir $ReportsDir
    Write-GuiLog "Relatório HTML gerado: $path"
    Start-Process $path
})

$UI.BtnExportTxt.Add_Click({
    if (-not $Script:State.LastDiag) {
        [System.Windows.MessageBox]::Show("Execute primeiro o Diagnóstico Completo (1-Clique).", "ISAAC", "OK", "Warning") | Out-Null
        return
    }
    $path = Export-IsaacTxtReport -Diagnostico $Script:State.LastDiag -OutputDir $ReportsDir
    Write-GuiLog "Relatório TXT gerado: $path"
    Start-Process notepad.exe $path
})

$UI.BtnExportJson.Add_Click({
    if (-not $Script:State.LastDiag) {
        [System.Windows.MessageBox]::Show("Execute primeiro o Diagnóstico Completo (1-Clique).", "ISAAC", "OK", "Warning") | Out-Null
        return
    }
    $path = Export-IsaacJsonReport -Diagnostico $Script:State.LastDiag -OutputDir $ReportsDir
    Write-GuiLog "Relatório JSON gerado: $path"
    [System.Windows.MessageBox]::Show("JSON exportado em:`n$path", "ISAAC", "OK", "Information") | Out-Null
})

$UI.BtnExportInv.Add_Click({
    $sys = if ($Script:State.LastSys) { $Script:State.LastSys } else { Get-IsaacSystemInfo }
    $path = Export-IsaacInventoryFile -Sistema $sys -OutputDir $ReportsDir -AlsoSaveToCRoot
    Write-GuiLog "Inventário gerado em: $path (e C:\identificacao-$($sys.Host).txt)"
    Start-Process notepad.exe $path
})

$UI.BtnOpenReports.Add_Click({
    Start-Process explorer.exe $ReportsDir
})

$UI.BtnClearLog.Add_Click({
    $UI.TxtLogConsole.Clear()
})

# ============================================================
# EVENTOS - CHECKLIST / ROTINA AUTOMATIZADA
# ============================================================
$UI.BtnPresetQuick.Add_Click({
    $UI.ChkStepSystem.IsChecked   = $true
    $UI.ChkStepRam.IsChecked      = $true
    $UI.ChkStepDisk.IsChecked     = $true
    $UI.ChkStepNet.IsChecked      = $true
    $UI.ChkStepDrivers.IsChecked  = $false
    $UI.ChkStepServices.IsChecked = $false
    $UI.ChkAutoFixServices.IsChecked  = $false
    $UI.ChkAutoCleanTemp.IsChecked    = $false
    $UI.ChkAutoCleanRecycle.IsChecked = $false
    $UI.ChkAutoDism.IsChecked         = $false
    $UI.ChkAutoSfc.IsChecked          = $false
    $UI.ChkAutoExportReport.IsChecked = $false
})

$UI.BtnPresetFull.Add_Click({
    $UI.ChkStepSystem.IsChecked   = $true
    $UI.ChkStepRam.IsChecked      = $true
    $UI.ChkStepDisk.IsChecked     = $true
    $UI.ChkStepNet.IsChecked      = $true
    $UI.ChkStepDrivers.IsChecked  = $true
    $UI.ChkStepServices.IsChecked = $true
    $UI.ChkAutoFixServices.IsChecked  = $false
    $UI.ChkAutoCleanTemp.IsChecked    = $false
    $UI.ChkAutoCleanRecycle.IsChecked = $false
    $UI.ChkAutoDism.IsChecked         = $true
    $UI.ChkAutoSfc.IsChecked          = $false
    $UI.ChkAutoExportReport.IsChecked = $true
})

$UI.BtnPresetMaint.Add_Click({
    $UI.ChkStepSystem.IsChecked   = $true
    $UI.ChkStepRam.IsChecked      = $true
    $UI.ChkStepDisk.IsChecked     = $true
    $UI.ChkStepNet.IsChecked      = $true
    $UI.ChkStepDrivers.IsChecked  = $true
    $UI.ChkStepServices.IsChecked = $true
    $UI.ChkAutoFixServices.IsChecked  = $true
    $UI.ChkAutoCleanTemp.IsChecked    = $true
    $UI.ChkAutoCleanRecycle.IsChecked = $false
    $UI.ChkAutoDism.IsChecked         = $true
    $UI.ChkAutoSfc.IsChecked          = $true
    $UI.ChkAutoExportReport.IsChecked = $true
})

$UI.BtnRunWorkflow.Add_Click({
    $cfg = @{
        StepSystem   = [bool]$UI.ChkStepSystem.IsChecked
        StepRam      = [bool]$UI.ChkStepRam.IsChecked
        StepDisk     = [bool]$UI.ChkStepDisk.IsChecked
        StepNet      = [bool]$UI.ChkStepNet.IsChecked
        StepDrivers  = [bool]$UI.ChkStepDrivers.IsChecked
        StepServices = [bool]$UI.ChkStepServices.IsChecked
        FixServices  = [bool]$UI.ChkAutoFixServices.IsChecked
        CleanTemp    = [bool]$UI.ChkAutoCleanTemp.IsChecked
        CleanRecycle = [bool]$UI.ChkAutoCleanRecycle.IsChecked
        RunDism      = [bool]$UI.ChkAutoDism.IsChecked
        RunSfc       = [bool]$UI.ChkAutoSfc.IsChecked
        ExportReport = [bool]$UI.ChkAutoExportReport.IsChecked
    }

    Start-IsaacBackgroundTask -Title "Executando Rotina Automatizada..." -Params $cfg -WorkScript {
        param($State, $Params, $ReportsDir)
        $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "WorkflowReset"; Data = $null })

        $addStep = {
            param([string]$Etapa, [string]$Status, [string]$Detalhe)
            $ts = Get-Date -Format "HH:mm:ss"
            $State.PendingUI.Enqueue([PSCustomObject]@{
                Type = "WorkflowStep"
                Data = [PSCustomObject]@{ Horario = $ts; Etapa = $Etapa; Status = $Status; Detalhe = $Detalhe }
            })
            $State.Logs.Enqueue("[$ts] [$Status] $Etapa -> $Detalhe")
        }

        $sys = $null; $ram = $null; $disk = $null; $net = $null; $drv = $null; $svc = $null

        if ($Params.StepSystem) {
            $State.Progress = 12; $State.StatusText = "Rotina: Sistema & Firmware"
            $sys = Get-IsaacSystemInfo
            & $addStep "Sistema & Firmware" "OK" "$($sys.Host) | $($sys.ModoFirmware) | Uptime $($sys.UptimeTexto)"
        }
        if ($Params.StepRam) {
            $State.Progress = 24; $State.StatusText = "Rotina: Memória RAM"
            $ram = Get-IsaacRamInfo
            & $addStep "Memória RAM" $ram.Status "$($ram.UsadaGB)/$($ram.TotalGB) GB ($($ram.UsoPct)%) | Eventos 7d: $($ram.Eventos.Count)"
        }
        if ($Params.StepDisk) {
            $State.Progress = 36; $State.StatusText = "Rotina: Armazenamento"
            $disk = Get-IsaacDiskInfo -IncludeTempScan
            $sysD = $disk.Unidades | Where-Object { $_.Unidade -eq $env:SystemDrive } | Select-Object -First 1
            $stD = if ($sysD) { $sysD.Status } else { "OK" }
            $msgD = if ($sysD) { "$($sysD.Unidade) $($sysD.LivreGB) GB livres ($($sysD.LivrePct)%) | Temp: $($disk.TempGB) GB" } else { "Discos verificados" }
            & $addStep "Armazenamento" $stD $msgD
        }
        if ($Params.StepNet) {
            $State.Progress = 50; $State.StatusText = "Rotina: Conectividade de Rede"
            $net = Invoke-IsaacNetworkTest -QtdPings 4
            & $addStep "Rede & Conectividade" $net.StatusFinal $net.Diagnostico
        }
        if ($Params.StepDrivers) {
            $State.Progress = 60; $State.StatusText = "Rotina: Drivers"
            $drv = Get-IsaacDriversInfo
            & $addStep "Drivers & Dispositivos" $drv.Status "Erros: $($drv.TotalErros) | Assinados: $($drv.TotalDrivers)"
        }
        if ($Params.StepServices) {
            $State.Progress = 68; $State.StatusText = "Rotina: Serviços Críticos"
            $svc = Get-IsaacServicesInfo
            & $addStep "Serviços Críticos" $svc.Status "Críticos parados: $($svc.CriticosImp)"
        }
        if ($Params.FixServices) {
            $State.Progress = 75; $State.StatusText = "Rotina: Corrigindo Serviços"
            $resSvc = Repair-IsaacImportantServices
            & $addStep "Auto-correção Serviços" "OK" ($resSvc -join " | ")
        }
        if ($Params.CleanTemp) {
            $State.Progress = 80; $State.StatusText = "Rotina: Limpando Temporários"
            $resTmp = Clear-IsaacTempFiles
            & $addStep "Limpeza de Temporários" "OK" "Removidos: $($resTmp.ItensRemovidos) (Em uso: $($resTmp.IgnoradosEmUso))"
        }
        if ($Params.CleanRecycle) {
            $State.Progress = 84; $State.StatusText = "Rotina: Esvaziando Lixeira"
            $resRec = Clear-IsaacRecycleBin
            & $addStep "Limpeza da Lixeira" $(if ($resRec.Sucesso) { "OK" } else { "ATENCAO" }) $resRec.Mensagem
        }
        if ($Params.RunDism) {
            $State.Progress = 88; $State.StatusText = "Rotina: DISM CheckHealth"
            Invoke-IsaacWindowsRepair -Operacao "DISM_Check" -OnLog { param($m) $State.Logs.Enqueue("[DISM] $m") }
            & $addStep "DISM /CheckHealth" "OK" "Verificação de imagem concluída (veja log)."
        }
        if ($Params.RunSfc) {
            $State.Progress = 93; $State.StatusText = "Rotina: SFC /scannow"
            Invoke-IsaacWindowsRepair -Operacao "SFC" -OnLog { param($m) $State.Logs.Enqueue("[SFC] $m") }
            & $addStep "SFC /scannow" "OK" "Verificação de arquivos de sistema concluída (veja log)."
        }
        if ($Params.ExportReport) {
            $State.Progress = 97; $State.StatusText = "Rotina: Exportando Relatórios"
            $diag = Invoke-IsaacFullDiagnosis
            $htmlP = Export-IsaacHtmlReport -Diagnostico $diag -OutputDir $ReportsDir
            $jsonP = Export-IsaacJsonReport -Diagnostico $diag -OutputDir $ReportsDir
            $invP  = Export-IsaacInventoryFile -Sistema $diag.Sistema -OutputDir $ReportsDir -AlsoSaveToCRoot
            $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "FullDiag"; Data = $diag })
            & $addStep "Exportação Automática" "OK" "HTML, JSON e Inventário salvos em Reports."
        }
    }
})

# ============================================================
# EVENTOS - MÓDULOS INDIVIDUAIS
# ============================================================
$UI.BtnRefreshHardware.Add_Click({
    Start-IsaacBackgroundTask -Title "Coletando Hardware e Memória RAM..." -WorkScript {
        param($State, $Params, $ReportsDir)
        $sys = Get-IsaacSystemInfo
        $ram = Get-IsaacRamInfo
        $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "SystemOnly"; Data = @{ Sys = $sys; Ram = $ram } })
    }
})

$UI.BtnOpenMdsched.Add_Click({ Start-Process "mdsched.exe" })

$UI.BtnRefreshDisk.Add_Click({
    Start-IsaacBackgroundTask -Title "Analisando Discos e Temporários..." -WorkScript {
        param($State, $Params, $ReportsDir)
        $d = Get-IsaacDiskInfo -IncludeTempScan
        $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "DiskOnly"; Data = $d })
    }
})

$UI.BtnCleanTemp.Add_Click({
    if ([System.Windows.MessageBox]::Show("Deseja limpar os arquivos temporários (%TEMP% e Windows\Temp)?", "Confirmar Limpeza", "YesNo", "Question") -ne "Yes") { return }
    Start-IsaacBackgroundTask -Title "Limpando Arquivos Temporários..." -WorkScript {
        param($State, $Params, $ReportsDir)
        $r = Clear-IsaacTempFiles
        $ts = Get-Date -Format "HH:mm:ss"
        $State.Logs.Enqueue("[$ts] Limpeza Temp: $($r.ItensRemovidos) removidos, $($r.IgnoradosEmUso) em uso.")
        $d = Get-IsaacDiskInfo -IncludeTempScan
        $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "DiskOnly"; Data = $d })
    }
})

$UI.BtnEmptyRecycle.Add_Click({
    if ([System.Windows.MessageBox]::Show("Deseja esvaziar a Lixeira do Windows?", "Confirmar Limpeza", "YesNo", "Warning") -ne "Yes") { return }
    Start-IsaacBackgroundTask -Title "Esvaziando Lixeira..." -WorkScript {
        param($State, $Params, $ReportsDir)
        $r = Clear-IsaacRecycleBin
        $ts = Get-Date -Format "HH:mm:ss"
        $State.Logs.Enqueue("[$ts] Lixeira: $($r.Mensagem)")
        $d = Get-IsaacDiskInfo -IncludeTempScan
        $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "DiskOnly"; Data = $d })
    }
})

$UI.BtnDiskChkdsk.Add_Click({
    Start-IsaacBackgroundTask -Title "Executando CHKDSK $($env:SystemDrive) /scan..." -WorkScript {
        param($State, $Params, $ReportsDir)
        Invoke-IsaacWindowsRepair -Operacao "CHKDSK" -OnLog { param($m) $State.Logs.Enqueue("[CHKDSK] $m") }
    }
})

$UI.BtnRunNetTest.Add_Click({
    $pings = 6
    [void][int]::TryParse($UI.TxtNetPingCount.Text, [ref]$pings)
    if ($pings -lt 1 -or $pings -gt 30) { $pings = 6 }
    $rota = [bool]$UI.ChkNetTraceRoute.IsChecked

    Start-IsaacBackgroundTask -Title "Testando Conectividade de Rede..." -Params @{ Pings = $pings; Rota = $rota } -WorkScript {
        param($State, $Params, $ReportsDir)
        $net = Invoke-IsaacNetworkTest -QtdPings $Params.Pings -IncluirRota:$Params.Rota
        $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "NetOnly"; Data = $net })
        $ts = Get-Date -Format "HH:mm:ss"
        $State.Logs.Enqueue("[$ts] Rede [$($net.StatusFinal)]: $($net.Diagnostico)")
    }
})

$UI.BtnFlushDns.Add_Click({
    $out = Invoke-IsaacNetworkReset -Modo "FlushDNS"
    Write-GuiLog "Flush DNS: $out"
})

$UI.BtnRenewIp.Add_Click({
    Start-IsaacBackgroundTask -Title "Renovando IP (ipconfig /release & /renew)..." -WorkScript {
        param($State, $Params, $ReportsDir)
        $out = Invoke-IsaacNetworkReset -Modo "RenewIP"
        $State.Logs.Enqueue($out)
    }
})

# Processos & Startup
$UI.TxtProcFilter.Add_TextChanged({ Apply-ProcessFilter })

$UI.BtnRefreshProc.Add_Click({
    Start-IsaacBackgroundTask -Title "Carregando Processos e Inicialização..." -WorkScript {
        param($State, $Params, $ReportsDir)
        $p = Get-IsaacProcessesInfo
        $s = Get-IsaacStartupInfo
        $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "ProcsStartup"; Data = @{ Procs = $p; Startup = $s } })
    }
})

$UI.BtnTopCpu.Add_Click({
    $Script:State.ProcessesCache = @($Script:State.ProcessesCache | Sort-Object CpuDelta -Descending)
    Apply-ProcessFilter
})

$UI.BtnTopRam.Add_Click({
    $Script:State.ProcessesCache = @($Script:State.ProcessesCache | Sort-Object MemoriaMB -Descending)
    Apply-ProcessFilter
})

$UI.BtnKillProc.Add_Click({
    $sel = $UI.GridProcesses.SelectedItem
    if (-not $sel) {
        [System.Windows.MessageBox]::Show("Selecione um processo na tabela primeiro.", "ISAAC", "OK", "Information") | Out-Null
        return
    }
    if ([System.Windows.MessageBox]::Show("Encerrar o processo '$($sel.Nome)' (PID $($sel.PID))?", "Confirmar Encerramento", "YesNo", "Warning") -eq "Yes") {
        $res = Stop-IsaacProcessById -ProcessId $sel.PID
        Write-GuiLog $res.Mensagem
        $UI.BtnRefreshProc.RaiseEvent((New-Object System.Windows.RoutedEventArgs([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
    }
})

$UI.BtnOpenTaskMgr.Add_Click({ Start-Process "taskmgr.exe" })

# Serviços & Drivers
$UI.TxtSvcFilter.Add_TextChanged({ Apply-ServiceFilter })

$UI.BtnRefreshSvc.Add_Click({
    $idx = $UI.CmbSvcView.SelectedIndex
    Start-IsaacBackgroundTask -Title "Carregando Serviços do Windows..." -Params @{ ViewIdx = $idx } -WorkScript {
        param($State, $Params, $ReportsDir)
        $incAll = ($Params.ViewIdx -eq 2)
        $svc = Get-IsaacServicesInfo -IncluirTodos:$incAll
        $list = switch ($Params.ViewIdx) {
            0 { $svc.Importantes }
            1 { $svc.AutoParados }
            default { $svc.Todos }
        }
        $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "Services"; Data = $list })
    }
})

foreach ($pair in @(@{Btn=$UI.BtnSvcStart; Act="Start"}, @{Btn=$UI.BtnSvcStop; Act="Stop"}, @{Btn=$UI.BtnSvcRestart; Act="Restart"})) {
    $actName = $pair.Act
    $pair.Btn.Add_Click({
        $sel = $UI.GridServices.SelectedItem
        if (-not $sel) {
            [System.Windows.MessageBox]::Show("Selecione um serviço na lista.", "ISAAC", "OK", "Information") | Out-Null
            return
        }
        $res = Invoke-IsaacServiceAction -ServiceName $sel.Nome -Action $actName
        Write-GuiLog $res.Mensagem
        $UI.BtnRefreshSvc.RaiseEvent((New-Object System.Windows.RoutedEventArgs([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
    }.GetNewClosure())
}

$UI.BtnSvcFixAll.Add_Click({
    Start-IsaacBackgroundTask -Title "Iniciando Serviços Críticos Automáticos Parados..." -WorkScript {
        param($State, $Params, $ReportsDir)
        $logs = Repair-IsaacImportantServices
        foreach ($l in $logs) { $State.Logs.Enqueue("[SVC] $l") }
        $svc = Get-IsaacServicesInfo
        $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "Services"; Data = $svc.Importantes })
    }
})

$UI.BtnRefreshDrivers.Add_Click({
    Start-IsaacBackgroundTask -Title "Verificando Drivers e Dispositivos..." -WorkScript {
        param($State, $Params, $ReportsDir)
        $drv = Get-IsaacDriversInfo
        $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "Drivers"; Data = $drv })
    }
})

$UI.BtnOpenDevMgmt.Add_Click({ Start-Process "devmgmt.msc" })

# Reparo Windows & Conta de Suporte
$repairMap = @{
    "BtnSfc"            = "SFC"
    "BtnDismCheck"      = "DISM_Check"
    "BtnDismScan"       = "DISM_Scan"
    "BtnDismRestore"    = "DISM_Restore"
    "BtnWinUpdateReset" = "WinUpdateReset"
    "BtnChkdskRepair"   = "CHKDSK"
    "BtnFullRepair"     = "FullRepair"
}

foreach ($btnKey in $repairMap.Keys) {
    $op = $repairMap[$btnKey]
    $UI[$btnKey].Add_Click({
        if (-not (Test-IsaacAdmin)) {
            [System.Windows.MessageBox]::Show("Esta operação requer privilégios de Administrador. Execute via Start-ISAAC-GUI.bat.", "Permissão Insuficiente", "OK", "Warning") | Out-Null
            return
        }
        if ($op -in @("FullRepair", "DISM_Restore", "SFC")) {
            if ([System.Windows.MessageBox]::Show("Executar '$op'? Esta operação pode levar alguns minutos.", "Confirmar Reparo", "YesNo", "Question") -ne "Yes") { return }
        }
        Start-IsaacBackgroundTask -Title "Executando Reparo: $op..." -Params @{ Op = $op } -WorkScript {
            param($State, $Params, $ReportsDir)
            Invoke-IsaacWindowsRepair -Operacao $Params.Op -OnLog { param($m) $State.Logs.Enqueue("[REPAIR] $m") }
        }
    }.GetNewClosure())
}

$UI.BtnCreateSupport.Add_Click({
    $user = $UI.TxtSupUser.Text.Trim()
    $pass = $UI.TxtSupPass.Text
    $adm  = [bool]$UI.ChkSupAdmin.IsChecked
    $noEx = [bool]$UI.ChkSupNoExpire.IsChecked

    if (-not $user -or -not $pass) {
        [System.Windows.MessageBox]::Show("Informe usuário e senha.", "ISAAC", "OK", "Warning") | Out-Null
        return
    }
    if ([System.Windows.MessageBox]::Show("Criar ou atualizar a conta local '$user'?", "Confirmar Provisionamento", "YesNo", "Question") -ne "Yes") { return }

    $res = Invoke-IsaacSupportAccount -Usuario $user -SenhaPlain $pass -Administrador $adm -SenhaNuncaExpira $noEx
    foreach ($l in $res.Logs) { Write-GuiLog $l }
    $icon = if ($res.Sucesso) { "Information" } else { "Error" }
    [System.Windows.MessageBox]::Show(($res.Logs -join "`n"), "Conta de Suporte", "OK", $icon) | Out-Null
})

$UI.BtnLaunchLegacy.Add_Click({
    $item = $UI.CmbLegacyModule.SelectedItem.Content
    $scriptFile = Join-Path $RootDir "Core\$item"
    if (Test-Path $scriptFile) {
        Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$scriptFile`""
        Write-GuiLog "Módulo legado aberto em console externo: $item"
    }
})

# Carregamento inicial leve ao abrir a janela
$Window.Add_Loaded({
    Write-GuiLog "ISAAC v4.0 GUI inicializado. Pasta de relatórios: $ReportsDir"
    Start-IsaacBackgroundTask -Title "Coletando identificação inicial da máquina..." -WorkScript {
        param($State, $Params, $ReportsDir)
        $sys = Get-IsaacSystemInfo
        $ram = Get-IsaacRamInfo
        $State.PendingUI.Enqueue([PSCustomObject]@{ Type = "SystemOnly"; Data = @{ Sys = $sys; Ram = $ram } })
    }
})

$Window.Add_Closed({
    $Timer.Stop()
})

[void]$Window.ShowDialog()
