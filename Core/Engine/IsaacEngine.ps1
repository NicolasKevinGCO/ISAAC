# ============================================================
# ISAAC // CORE DIAGNOSTIC & AUTOMATION ENGINE
# PowerShell 5.1+
# Camada desacoplada de dados e automação (sem Read-Host/UI)
# ============================================================

$Script:IsaacEngineVersion = "4.0.0-GUI"

$Script:ServicosImportantes = @(
    "wuauserv",
    "bits",
    "Dnscache",
    "Dhcp",
    "Spooler",
    "WinDefend",
    "LanmanWorkstation",
    "LanmanServer"
)

function Test-IsaacAdmin {
    $identidade = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal  = New-Object Security.Principal.WindowsPrincipal($identidade)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function ConvertTo-IsaacGB {
    param([double]$Bytes)
    if ($Bytes -le 0) { return 0 }
    return [math]::Round($Bytes / 1GB, 2)
}

function ConvertTo-IsaacMB {
    param([double]$Bytes)
    if ($Bytes -le 0) { return 0 }
    return [math]::Round($Bytes / 1MB, 0)
}

function New-IsaacFinding {
    param(
        [string]$Categoria,
        [ValidateSet("OK", "ATENCAO", "CRITICO", "INFO")]
        [string]$Status,
        [string]$Mensagem,
        [int]$Pontuacao = 10,
        [string]$AcaoRecomendada = ""
    )

    if (-not $AcaoRecomendada -and ($Status -in @("ATENCAO", "CRITICO"))) {
        switch -Wildcard ($Categoria) {
            "CPU*"      { $AcaoRecomendada = "Verificar processos com alto consumo de CPU na aba Processos." }
            "RAM*"      { $AcaoRecomendada = "Verificar processos com alto consumo de memória e módulos instalados." }
            "Uptime*"   { $AcaoRecomendada = "Avaliar reinicialização do equipamento para aplicar atualizações e limpar estado." }
            "Disco*"    { $AcaoRecomendada = "Executar limpeza de temporários/lixeira ou avaliar expansão de disco." }
            "Temp*"     { $AcaoRecomendada = "Executar limpeza automática de arquivos temporários na aba Disco & Limpeza." }
            "Rede*"     { $AcaoRecomendada = "Verificar adaptador, cabo/Wi-Fi, gateway, DNS ou executar Flush DNS / Renew IP." }
            "Drivers*"  { $AcaoRecomendada = "Abrir Gerenciador de Dispositivos e atualizar/reinstalar drivers com erro." }
            "Serviços*" { $AcaoRecomendada = "Iniciar os serviços automáticos parados na aba Serviços & Drivers." }
            "Firmware*" { $AcaoRecomendada = "Verificar configurações de UEFI, Secure Boot e TPM na BIOS/UEFI." }
            default     { $AcaoRecomendada = "Realizar análise técnica detalhada da categoria." }
        }
    }

    return [PSCustomObject]@{
        Categoria       = $Categoria
        Status          = $Status
        Mensagem        = $Mensagem
        Pontuacao       = $Pontuacao
        AcaoRecomendada = $AcaoRecomendada
    }
}

# ============================================================
# 1. SISTEMA, HARDWARE BASE, FIRMWARE, SEGURANÇA & BATERIA
# ============================================================
function Get-IsaacSystemInfo {
    $computador = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
    $windows    = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $cpu        = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $bios       = Get-CimInstance Win32_BIOS -ErrorAction SilentlyContinue | Select-Object -First 1
    $placaMae   = Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue | Select-Object -First 1

    $dataBios = "Não informado"
    if ($bios -and $bios.ReleaseDate) {
        $dataBios = $bios.ReleaseDate.ToString("dd/MM/yyyy")
    }

    # Firmware / Boot Mode
    $modoFirmware = "Desconhecido"
    try {
        $firmwareTipo = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control" -Name PEFirmwareType -ErrorAction Stop).PEFirmwareType
        switch ($firmwareTipo) {
            1 { $modoFirmware = "Legacy BIOS" }
            2 { $modoFirmware = "UEFI" }
        }
    } catch {}

    # Secure Boot
    $secureBootTexto = "Não disponível"
    $secureBootAtivo = $null
    try {
        $sb = Confirm-SecureBootUEFI -ErrorAction Stop
        $secureBootAtivo = [bool]$sb
        $secureBootTexto = if ($sb) { "Ativado" } else { "Desativado" }
    } catch {}

    # TPM
    $tpmInfo = [PSCustomObject]@{
        Presente   = $false
        Pronto     = $false
        Habilitado = $false
        Ativado    = $false
        Resumo     = "Não detectado / Sem permissão"
    }
    try {
        $tpm = Get-Tpm -ErrorAction Stop
        if ($tpm) {
            $tpmInfo = [PSCustomObject]@{
                Presente   = [bool]$tpm.TpmPresent
                Pronto     = [bool]$tpm.TpmReady
                Habilitado = [bool]$tpm.TpmEnabled
                Ativado    = [bool]$tpm.TpmActivated
                Resumo     = if ($tpm.TpmPresent -and $tpm.TpmReady) { "Presente e Pronto" } elseif ($tpm.TpmPresent) { "Presente (Não pronto)" } else { "Ausente" }
            }
        }
    } catch {}

    # Uptime
    $ultimoBoot = $null
    $uptimeSpan = [TimeSpan]::Zero
    if ($windows -and $windows.LastBootUpTime) {
        $ultimoBoot = $windows.LastBootUpTime
        $uptimeSpan = (Get-Date) - $ultimoBoot
    }

    # CPU Load
    $cpuLoad = 0
    try {
        $avg = (Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Measure-Object LoadPercentage -Average).Average
        if ($null -ne $avg) { $cpuLoad = [math]::Round($avg, 0) }
    } catch {}

    # Bateria
    $bateriaInfo = [PSCustomObject]@{
        Detectada = $false
        Carga     = $null
        Estado    = "Sem bateria"
        Status    = "INFO"
    }
    try {
        $bat = Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($bat) {
            $mapaEstados = @{
                1 = "Descarregando"; 2 = "AC / Carregando"; 3 = "Totalmente carregada"
                4 = "Baixa"; 5 = "Criticamente baixa"; 6 = "Carregando"
                7 = "Carregando / alta"; 8 = "Carregando / baixa"; 9 = "Carregando / crítica"
                10 = "Indefinido"; 11 = "Parcialmente carregada"
            }
            $estadoTxt = if ($mapaEstados.ContainsKey([int]$bat.BatteryStatus)) { $mapaEstados[[int]$bat.BatteryStatus] } else { "Desconhecido" }
            $batStatus = if ($bat.EstimatedChargeRemaining -lt 15 -and $bat.BatteryStatus -eq 1) { "ATENCAO" } else { "OK" }
            $bateriaInfo = [PSCustomObject]@{
                Detectada = $true
                Carga     = [int]$bat.EstimatedChargeRemaining
                Estado    = $estadoTxt
                Status    = $batStatus
            }
        }
    } catch {}

    $installDateTxt = if ($windows -and $windows.InstallDate) { $windows.InstallDate.ToString("dd/MM/yyyy HH:mm") } else { "Não informado" }
    $ultimoBootTxt  = if ($ultimoBoot) { $ultimoBoot.ToString("dd/MM/yyyy HH:mm:ss") } else { "Não informado" }

    return [PSCustomObject]@{
        ColetadoEm     = (Get-Date).ToString("dd/MM/yyyy HH:mm:ss")
        IsAdmin        = Test-IsaacAdmin
        Host           = $env:COMPUTERNAME
        Usuario        = $env:USERNAME
        Fabricante     = if ($computador) { $computador.Manufacturer } else { "-" }
        Modelo         = if ($computador) { $computador.Model } else { "-" }
        Serial         = if ($bios) { $bios.SerialNumber } else { "-" }
        PlacaMae       = if ($placaMae) { "$($placaMae.Manufacturer) $($placaMae.Product)" } else { "-" }
        PlacaMaeVer    = if ($placaMae) { $placaMae.Version } else { "-" }
        BiosFabricante = if ($bios) { $bios.Manufacturer } else { "-" }
        BiosVersao     = if ($bios) { $bios.SMBIOSBIOSVersion } else { "-" }
        BiosData       = $dataBios
        ModoFirmware   = $modoFirmware
        SecureBoot     = $secureBootTexto
        SecureBootOn   = $secureBootAtivo
        TPM            = $tpmInfo
        SO             = if ($windows) { $windows.Caption } else { "-" }
        VersaoSO       = if ($windows) { $windows.Version } else { "-" }
        BuildSO        = if ($windows) { $windows.BuildNumber } else { "-" }
        Arquitetura    = if ($windows) { $windows.OSArchitecture } else { "-" }
        DataInstalacao = $installDateTxt
        UltimoBoot     = $ultimoBootTxt
        UptimeDias     = [int]$uptimeSpan.Days
        UptimeHoras    = [int]$uptimeSpan.Hours
        UptimeMinutos  = [int]$uptimeSpan.Minutes
        UptimeTexto    = "{0}d {1}h {2}m" -f [int]$uptimeSpan.Days, [int]$uptimeSpan.Hours, [int]$uptimeSpan.Minutes
        CpuNome        = if ($cpu) { $cpu.Name.Trim() } else { "-" }
        CpuNucleos     = if ($cpu) { [int]$cpu.NumberOfCores } else { 0 }
        CpuThreads     = if ($cpu) { [int]$cpu.NumberOfLogicalProcessors } else { 0 }
        CpuClockAtual  = if ($cpu) { [int]$cpu.CurrentClockSpeed } else { 0 }
        CpuClockMax    = if ($cpu) { [int]$cpu.MaxClockSpeed } else { 0 }
        CpuUsoPct      = $cpuLoad
        Bateria        = $bateriaInfo
    }
}

# ============================================================
# 2. MEMÓRIA RAM
# ============================================================
function Get-IsaacRamInfo {
    $comp = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
    $os   = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue

    $totalBytes = if ($comp) { [double]$comp.TotalPhysicalMemory } else { 0 }
    $livreBytes = if ($os) { [double]$os.FreePhysicalMemory * 1KB } else { 0 }
    $usadaBytes = [math]::Max([double]0, [double]($totalBytes - $livreBytes))

    $totalGB = ConvertTo-IsaacGB $totalBytes
    $usadaGB = ConvertTo-IsaacGB $usadaBytes
    $livreGB = ConvertTo-IsaacGB $livreBytes
    $usoPct  = if ($totalBytes -gt 0) { [math]::Round(($usadaBytes / $totalBytes) * 100, 0) } else { 0 }

    $modulos = @()
    $idx = 1
    foreach ($m in (Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue)) {
        $modulos += [PSCustomObject]@{
            Indice       = $idx
            CapacidadeGB = ConvertTo-IsaacGB $m.Capacity
            Fabricante   = if ($m.Manufacturer) { $m.Manufacturer.Trim() } else { "-" }
            PartNumber   = if ($m.PartNumber) { $m.PartNumber.Trim() } else { "-" }
            Velocidade   = "$($m.Speed) MHz"
            Slot         = $m.DeviceLocator
        }
        $idx++
    }

    $topProcessos = @(Get-Process -ErrorAction SilentlyContinue |
        Sort-Object WorkingSet64 -Descending |
        Select-Object -First 10 |
        ForEach-Object {
            [PSCustomObject]@{
                PID       = $_.Id
                Nome      = $_.ProcessName
                MemoriaMB = ConvertTo-IsaacMB $_.WorkingSet64
            }
        })

    $eventos = @()
    try {
        $eventos = @(Get-WinEvent -FilterHashtable @{
                LogName   = "System"
                StartTime = (Get-Date).AddDays(-7)
            } -ErrorAction SilentlyContinue |
            Where-Object { $_.ProviderName -match "Memory|WHEA" } |
            Select-Object -First 15 |
            ForEach-Object {
                [PSCustomObject]@{
                    Data   = $_.TimeCreated.ToString("dd/MM/yyyy HH:mm:ss")
                    Origem = $_.ProviderName
                    EventId = $_.Id
                    Resumo = if ($_.Message) { ($_.Message -split "`r?`n")[0] } else { "-" }
                }
            })
    } catch {}

    $status = if ($livreGB -lt 1) { "CRITICO" } elseif ($livreGB -lt 2) { "ATENCAO" } else { "OK" }

    return [PSCustomObject]@{
        TotalGB      = $totalGB
        UsadaGB      = $usadaGB
        LivreGB      = $livreGB
        UsoPct       = $usoPct
        Status       = $status
        QtdModulos   = $modulos.Count
        Modulos      = $modulos
        TopProcessos = $topProcessos
        Eventos      = $eventos
    }
}

# ============================================================
# 3. ARMAZENAMENTO E LIMPEZA
# ============================================================
function Get-IsaacDiskInfo {
    param([switch]$IncludeTempScan)

    $unidades = @()
    foreach ($d in (Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" -ErrorAction SilentlyContinue)) {
        if ($d.Size -le 0) { continue }
        $totalGB = ConvertTo-IsaacGB $d.Size
        $livreGB = ConvertTo-IsaacGB $d.FreeSpace
        $usadoGB = [math]::Round($totalGB - $livreGB, 2)
        $livrePct = [math]::Round(($d.FreeSpace / $d.Size) * 100, 0)
        $status = if ($livrePct -lt 10) { "CRITICO" } elseif ($livrePct -lt 20) { "ATENCAO" } else { "OK" }

        $unidades += [PSCustomObject]@{
            Unidade     = $d.DeviceID
            Rotulo      = if ($d.VolumeName) { $d.VolumeName } else { "Local Disk" }
            SistemaArq  = $d.FileSystem
            TotalGB     = $totalGB
            UsadoGB     = $usadoGB
            LivreGB     = $livreGB
            LivrePct    = $livrePct
            Status      = $status
        }
    }

    $discosFisicos = @()
    try {
        foreach ($pf in (Get-PhysicalDisk -ErrorAction SilentlyContinue)) {
            $discosFisicos += [PSCustomObject]@{
                Nome        = $pf.FriendlyName
                Tipo        = [string]$pf.MediaType
                Bus         = [string]$pf.BusType
                TamanhoGB   = ConvertTo-IsaacGB $pf.Size
                Saude       = [string]$pf.HealthStatus
                Operacional = ($pf.OperationalStatus -join ", ")
            }
        }
    } catch {}

    $tempGB = $null
    $lixeiraGB = $null
    if ($IncludeTempScan) {
        $tempBytes = 0
        foreach ($tp in @($env:TEMP, "$env:WINDIR\Temp")) {
            if (Test-Path $tp) {
                $sum = (Get-ChildItem -Path $tp -File -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
                if ($sum) { $tempBytes += $sum }
            }
        }
        $tempGB = ConvertTo-IsaacGB $tempBytes

        $recBytes = 0
        if (Test-Path 'C:\$Recycle.Bin') {
            $rsum = (Get-ChildItem -Path 'C:\$Recycle.Bin' -File -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
            if ($rsum) { $recBytes = $rsum }
        }
        $lixeiraGB = ConvertTo-IsaacGB $recBytes
    }

    return [PSCustomObject]@{
        Unidades      = $unidades
        DiscosFisicos = $discosFisicos
        TempGB        = $tempGB
        LixeiraGB     = $lixeiraGB
    }
}

function Clear-IsaacTempFiles {
    $removidos = 0
    $erros = 0
    foreach ($tp in @($env:TEMP, "$env:WINDIR\Temp")) {
        if (Test-Path $tp) {
            Get-ChildItem -Path $tp -Force -ErrorAction SilentlyContinue | ForEach-Object {
                try {
                    Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction Stop
                    $removidos++
                } catch {
                    $erros++
                }
            }
        }
    }
    return [PSCustomObject]@{
        ItensRemovidos = $removidos
        IgnoradosEmUso = $erros
    }
}

function Clear-IsaacRecycleBin {
    try {
        Clear-RecycleBin -Force -ErrorAction Stop
        return [PSCustomObject]@{ Sucesso = $true; Mensagem = "Lixeira esvaziada com sucesso." }
    } catch {
        return [PSCustomObject]@{ Sucesso = $false; Mensagem = $_.Exception.Message }
    }
}

# ============================================================
# 4. REDE & CONECTIVIDADE
# ============================================================
function Get-IsaacNetworkInfo {
    $adaptadores = @()
    try {
        $configs = Get-NetIPConfiguration -ErrorAction SilentlyContinue | Where-Object { $_.IPv4DefaultGateway }
        foreach ($cfg in $configs) {
            $ipv4 = ($cfg.IPv4Address | Select-Object -First 1).IPAddress
            $gw   = ($cfg.IPv4DefaultGateway | Select-Object -First 1).NextHop
            $dns  = ($cfg.DNSServer | Where-Object { $_.AddressFamily -eq 2 } | Select-Object -ExpandProperty ServerAddresses) -join ", "
            $adaptadores += [PSCustomObject]@{
                Interface = $cfg.InterfaceAlias
                Descricao = $cfg.InterfaceDescription
                IPv4      = $ipv4
                Gateway   = $gw
                DNS       = $dns
                Status    = "Conectado"
            }
        }
    } catch {}

    return [PSCustomObject]@{
        Sucesso     = ($adaptadores.Count -gt 0)
        Adaptadores = $adaptadores
        Principal   = ($adaptadores | Select-Object -First 1)
    }
}

function Invoke-IsaacNetworkTest {
    param(
        [int]$QtdPings = 6,
        [switch]$IncluirRota
    )

    $rede = Get-IsaacNetworkInfo
    $gatewayRes = [PSCustomObject]@{ Status = "CRITICO"; PerdaPct = 100; MediaMs = 0; Gateway = "-" }
    $internetRes = [PSCustomObject]@{ Status = "CRITICO"; PerdaPct = 100; MediaMs = 0 }
    $dnsRes = [PSCustomObject]@{ Status = "CRITICO"; MediaMs = 0; Detalhes = @() }
    $jitterRes = [PSCustomObject]@{ Status = "CRITICO"; JitterMs = 0; MediaMs = 0 }
    $httpsRes = [PSCustomObject]@{ Status = "CRITICO"; Codigo = 0; TempoMs = 0 }
    $rotaSaltos = @()

    if ($rede.Sucesso -and $rede.Principal.Gateway) {
        $gw = $rede.Principal.Gateway
        $gatewayRes.Gateway = $gw
        $pGw = @(Test-Connection -ComputerName $gw -Count $QtdPings -ErrorAction SilentlyContinue)
        if ($pGw.Count -gt 0) {
            $perda = [math]::Round((($QtdPings - $pGw.Count) / $QtdPings) * 100, 1)
            $media = [math]::Round(($pGw | Measure-Object ResponseTime -Average).Average, 2)
            $gatewayRes.PerdaPct = $perda
            $gatewayRes.MediaMs  = $media
            $gatewayRes.Status   = if ($perda -eq 0 -and $media -lt 10) { "OK" } elseif ($perda -lt 10) { "ATENCAO" } else { "CRITICO" }
        }
    }

    # Internet Ping (1.1.1.1 & 8.8.8.8)
    $destinos = @("1.1.1.1", "8.8.8.8")
    $pingsInt = @()
    foreach ($d in $destinos) {
        $pingsInt += @(Test-Connection -ComputerName $d -Count $QtdPings -ErrorAction SilentlyContinue)
    }
    if ($pingsInt.Count -gt 0) {
        $totalEnv = $QtdPings * $destinos.Count
        $perdaInt = [math]::Round((($totalEnv - $pingsInt.Count) / $totalEnv) * 100, 1)
        $mediaInt = [math]::Round(($pingsInt | Measure-Object ResponseTime -Average).Average, 2)
        $internetRes.PerdaPct = $perdaInt
        $internetRes.MediaMs  = $mediaInt
        $internetRes.Status   = if ($perdaInt -eq 0 -and $mediaInt -lt 80) { "OK" } elseif ($perdaInt -lt 10 -and $mediaInt -lt 150) { "ATENCAO" } else { "CRITICO" }

        # Jitter
        $tempos = @($pingsInt | ForEach-Object { [double]$_.ResponseTime })
        if ($tempos.Count -ge 2) {
            $diffs = @()
            for ($i = 1; $i -lt $tempos.Count; $i++) {
                $diffs += [math]::Abs($tempos[$i] - $tempos[$i - 1])
            }
            $jitter = [math]::Round(($diffs | Measure-Object -Average).Average, 2)
            $jitterRes.JitterMs = $jitter
            $jitterRes.MediaMs  = $mediaInt
            $jitterRes.Status   = if ($jitter -lt 15) { "OK" } elseif ($jitter -lt 30) { "ATENCAO" } else { "CRITICO" }
        }
    }

    # DNS
    $dnsTempos = @()
    $dnsFalhas = 0
    $dnsDetalhes = @()
    foreach ($dom in @("google.com", "cloudflare.com")) {
        $ini = Get-Date
        $res = Resolve-DnsName -Name $dom -ErrorAction SilentlyContinue
        $ms  = [math]::Round(((Get-Date) - $ini).TotalMilliseconds, 2)
        if ($res) {
            $dnsTempos += $ms
            $dnsDetalhes += "$dom : OK ($ms ms)"
        } else {
            $dnsFalhas++
            $dnsDetalhes += "$dom : FALHA"
        }
    }
    $dnsMedia = if ($dnsTempos.Count -gt 0) { [math]::Round(($dnsTempos | Measure-Object -Average).Average, 2) } else { 0 }
    $dnsStatus = if ($dnsFalhas -gt 0) { "CRITICO" } elseif ($dnsMedia -gt 120) { "ATENCAO" } else { "OK" }
    $dnsRes = [PSCustomObject]@{ Status = $dnsStatus; MediaMs = $dnsMedia; Detalhes = $dnsDetalhes }

    # HTTPS
    try {
        $iniH = Get-Date
        $resp = Invoke-WebRequest -Uri "https://www.google.com" -Method Head -UseBasicParsing -TimeoutSec 8 -ErrorAction Stop
        $msH  = [math]::Round(((Get-Date) - $iniH).TotalMilliseconds, 2)
        $stH  = if ($resp.StatusCode -ge 200 -and $resp.StatusCode -lt 400) { "OK" } else { "ATENCAO" }
        $httpsRes = [PSCustomObject]@{ Status = $stH; Codigo = [int]$resp.StatusCode; TempoMs = $msH }
    } catch {
        $httpsRes = [PSCustomObject]@{ Status = "CRITICO"; Codigo = 0; TempoMs = 0 }
    }

    # Rota opcional
    if ($IncluirRota) {
        try {
            $tr = Test-NetConnection -ComputerName "1.1.1.1" -TraceRoute -WarningAction SilentlyContinue -ErrorAction SilentlyContinue
            if ($tr -and $tr.TraceRoute) {
                $hop = 1
                foreach ($s in $tr.TraceRoute) {
                    $rotaSaltos += [PSCustomObject]@{ Salto = $hop; Endereco = $s }
                    $hop++
                }
            }
        } catch {}
    }

    # Parecer final
    $parecerStatus = "OK"
    $parecerTexto  = "Conectividade local, DNS, internet e HTTPS operando normalmente."
    if (-not $rede.Sucesso) {
        $parecerStatus = "CRITICO"
        $parecerTexto  = "Nenhum adaptador com gateway ativo encontrado. Verifique cabo/Wi-Fi ou DHCP."
    } elseif ($gatewayRes.Status -eq "CRITICO") {
        $parecerStatus = "CRITICO"
        $parecerTexto  = "Falha na comunicação com o gateway local ($($gatewayRes.Gateway))."
    } elseif ($dnsRes.Status -eq "CRITICO" -and $internetRes.Status -ne "CRITICO") {
        $parecerStatus = "ATENCAO"
        $parecerTexto  = "Conectividade IP ativa, porém resolução DNS falhou. Tente Flush DNS ou trocar DNS."
    } elseif ($internetRes.Status -eq "CRITICO") {
        $parecerStatus = "CRITICO"
        $parecerTexto  = "Gateway responde, mas não há resposta da internet externa (possível falha ISP)."
    } elseif ($jitterRes.Status -in @("ATENCAO", "CRITICO")) {
        $parecerStatus = $jitterRes.Status
        $parecerTexto  = "Conexão com variação de latência / jitter ($($jitterRes.JitterMs) ms)."
    } elseif ($httpsRes.Status -eq "CRITICO") {
        $parecerStatus = "ATENCAO"
        $parecerTexto  = "Internet responde ao ping, mas requisição HTTPS falhou (proxy/firewall/certificado)."
    }

    return [PSCustomObject]@{
        Rede          = $rede
        Gateway       = $gatewayRes
        Internet      = $internetRes
        DNS           = $dnsRes
        Jitter        = $jitterRes
        HTTPS         = $httpsRes
        Rota          = $rotaSaltos
        StatusFinal   = $parecerStatus
        Diagnostico   = $parecerTexto
    }
}

function Invoke-IsaacNetworkReset {
    param([ValidateSet("FlushDNS", "RenewIP")] [string]$Modo)
    if ($Modo -eq "FlushDNS") {
        $out = ipconfig /flushdns 2>&1 | Out-String
        return $out.Trim()
    } else {
        $out1 = ipconfig /release 2>&1 | Out-String
        $out2 = ipconfig /renew 2>&1 | Out-String
        return ($out1 + "`n" + $out2).Trim()
    }
}

# ============================================================
# 5. DRIVERS & DISPOSITIVOS
# ============================================================
function Get-IsaacDriversInfo {
    $erros = @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue |
        Where-Object { $_.ConfigManagerErrorCode -ne 0 } |
        Select-Object Name, Manufacturer, Status, ConfigManagerErrorCode)

    $drivers = @(Get-CimInstance Win32_PnPSignedDriver -ErrorAction SilentlyContinue |
        Where-Object { $_.DeviceName } |
        Select-Object DeviceName, Manufacturer, DriverVersion, @{
            Name = "DriverDate"
            Expression = { if ($_.DriverDate) { $_.DriverDate.ToString("dd/MM/yyyy") } else { "-" } }
        } |
        Sort-Object DeviceName)

    return [PSCustomObject]@{
        ComErro      = $erros
        TotalErros   = $erros.Count
        Drivers      = $drivers
        TotalDrivers = $drivers.Count
        Status       = if ($erros.Count -gt 0) { "CRITICO" } else { "OK" }
    }
}

# ============================================================
# 6. SERVIÇOS
# ============================================================
function Get-IsaacServicesInfo {
    param([switch]$IncluirTodos)

    $importantes = @()
    foreach ($nome in $Script:ServicosImportantes) {
        $svc = Get-Service -Name $nome -ErrorAction SilentlyContinue
        if ($svc) {
            $saude = if ($svc.Status -eq "Running") { "OK" } elseif ($svc.StartType -eq "Automatic") { "CRITICO" } else { "ATENCAO" }
            $importantes += [PSCustomObject]@{
                Nome        = $svc.Name
                DisplayName = $svc.DisplayName
                Status      = [string]$svc.Status
                StartType   = [string]$svc.StartType
                Saude       = $saude
            }
        }
    }

    $autoParados = @(Get-Service -ErrorAction SilentlyContinue |
        Where-Object { $_.StartType -eq "Automatic" -and $_.Status -ne "Running" } |
        Select-Object @{N="Nome";E={$_.Name}}, @{N="DisplayName";E={$_.DisplayName}}, @{N="Status";E={[string]$_.Status}}, @{N="StartType";E={[string]$_.StartType}}, @{N="Saude";E={"ATENCAO"}} |
        Sort-Object DisplayName)

    $todos = @()
    if ($IncluirTodos) {
        $todos = @(Get-Service -ErrorAction SilentlyContinue |
            Select-Object @{N="Nome";E={$_.Name}}, @{N="DisplayName";E={$_.DisplayName}}, @{N="Status";E={[string]$_.Status}}, @{N="StartType";E={[string]$_.StartType}}, @{N="Saude";E={if($_.Status -eq "Running"){"OK"}else{"INFO"}}} |
            Sort-Object DisplayName)
    }

    $criticosImp = @($importantes | Where-Object { $_.Saude -eq "CRITICO" }).Count
    $statusGeral = if ($criticosImp -gt 0) { "CRITICO" } elseif ($autoParados.Count -gt 5) { "ATENCAO" } else { "OK" }

    return [PSCustomObject]@{
        Importantes = $importantes
        AutoParados = $autoParados
        Todos       = $todos
        CriticosImp = $criticosImp
        Status      = $statusGeral
    }
}

function Invoke-IsaacServiceAction {
    param(
        [string]$ServiceName,
        [ValidateSet("Start", "Stop", "Restart")]
        [string]$Action
    )
    try {
        switch ($Action) {
            "Start"   { Start-Service -Name $ServiceName -ErrorAction Stop }
            "Stop"    { Stop-Service -Name $ServiceName -Force -ErrorAction Stop }
            "Restart" { Restart-Service -Name $ServiceName -Force -ErrorAction Stop }
        }
        return [PSCustomObject]@{ Sucesso = $true; Mensagem = "Serviço '$ServiceName': ação '$Action' concluída." }
    } catch {
        return [PSCustomObject]@{ Sucesso = $false; Mensagem = "Falha em '$ServiceName': $($_.Exception.Message)" }
    }
}

function Repair-IsaacImportantServices {
    $logs = @()
    foreach ($nome in $Script:ServicosImportantes) {
        $svc = Get-Service -Name $nome -ErrorAction SilentlyContinue
        if ($svc -and $svc.StartType -eq "Automatic" -and $svc.Status -ne "Running") {
            $res = Invoke-IsaacServiceAction -ServiceName $nome -Action "Start"
            $logs += $res.Mensagem
        }
    }
    if ($logs.Count -eq 0) {
        $logs += "Todos os serviços importantes automáticos já estavam em execução."
    }
    return $logs
}

# ============================================================
# 7. INICIALIZAÇÃO (STARTUP)
# ============================================================
function Get-IsaacStartupInfo {
    $locais = @(
        @{ Nome = "USUÁRIO ATUAL";   Caminho = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" },
        @{ Nome = "SISTEMA 64-BIT";  Caminho = "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run" },
        @{ Nome = "SISTEMA 32-BIT";  Caminho = "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run" }
    )

    $itens = @()
    foreach ($loc in $locais) {
        if (Test-Path $loc.Caminho) {
            $props = Get-ItemProperty $loc.Caminho -ErrorAction SilentlyContinue
            if ($props) {
                foreach ($p in $props.PSObject.Properties) {
                    if ($p.Name -notmatch "^PS") {
                        $itens += [PSCustomObject]@{
                            Origem   = $loc.Nome
                            Programa = $p.Name
                            Comando  = [string]$p.Value
                        }
                    }
                }
            }
        }
    }

    $pastas = @(
        "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup",
        "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Startup"
    )
    foreach ($pasta in $pastas) {
        if (Test-Path $pasta) {
            Get-ChildItem -Path $pasta -File -ErrorAction SilentlyContinue | ForEach-Object {
                $itens += [PSCustomObject]@{
                    Origem   = "PASTA STARTUP"
                    Programa = $_.Name
                    Comando  = $_.FullName
                }
            }
        }
    }

    return [PSCustomObject]@{
        Itens = $itens
        Total = $itens.Count
    }
}

# ============================================================
# 8. PROCESSOS
# ============================================================
function Get-IsaacProcessesInfo {
    $antes = @{}
    Get-Process -ErrorAction SilentlyContinue | ForEach-Object {
        try { $antes[$_.Id] = $_.CPU } catch {}
    }

    Start-Sleep -Milliseconds 900

    $lista = @()
    Get-Process -ErrorAction SilentlyContinue | ForEach-Object {
        $cpuDelta = 0
        try {
            if ($antes.ContainsKey($_.Id) -and $null -ne $antes[$_.Id] -and $null -ne $_.CPU) {
                $d = $_.CPU - $antes[$_.Id]
                if ($d -gt 0) { $cpuDelta = [math]::Round($d, 2) }
            }
        } catch {}

        $lista += [PSCustomObject]@{
            PID       = $_.Id
            Nome      = $_.ProcessName
            CpuDelta  = $cpuDelta
            MemoriaMB = ConvertTo-IsaacMB $_.WorkingSet64
        }
    }

    return [PSCustomObject]@{
        Todos   = @($lista | Sort-Object MemoriaMB -Descending)
        TopCPU  = @($lista | Sort-Object CpuDelta -Descending | Select-Object -First 10)
        TopRAM  = @($lista | Sort-Object MemoriaMB -Descending | Select-Object -First 10)
        Total   = $lista.Count
    }
}

function Stop-IsaacProcessById {
    param([int]$ProcessId)
    try {
        Stop-Process -Id $ProcessId -Force -ErrorAction Stop
        return [PSCustomObject]@{ Sucesso = $true; Mensagem = "Processo PID $ProcessId encerrado." }
    } catch {
        return [PSCustomObject]@{ Sucesso = $false; Mensagem = "Erro ao encerrar PID ${ProcessId}: $($_.Exception.Message)" }
    }
}

# ============================================================
# 9. REPARO WINDOWS (STREAMING) & CONTA DE SUPORTE
# ============================================================
function Invoke-IsaacProcessStream {
    param(
        [string]$FileName,
        [string]$Arguments,
        [scriptblock]$OnOutput
    )

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $FileName
    $psi.Arguments = $Arguments
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError  = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    $proc.Start() | Out-Null

    while (-not $proc.StandardOutput.EndOfStream) {
        $line = $proc.StandardOutput.ReadLine()
        if ($null -ne $line) {
            $clean = ($line -replace "`0", "").Trim()
            if ($clean -and $OnOutput) { & $OnOutput $clean }
        }
    }
    while (-not $proc.StandardError.EndOfStream) {
        $errLine = $proc.StandardError.ReadLine()
        if ($null -ne $errLine) {
            $cleanErr = ($errLine -replace "`0", "").Trim()
            if ($cleanErr -and $OnOutput) { & $OnOutput "[ERR] $cleanErr" }
        }
    }
    $proc.WaitForExit()
    return $proc.ExitCode
}

function Invoke-IsaacWindowsRepair {
    param(
        [ValidateSet("SFC", "DISM_Check", "DISM_Scan", "DISM_Restore", "CHKDSK", "WinUpdateReset", "FullRepair")]
        [string]$Operacao,
        [scriptblock]$OnLog
    )

    $log = { param($msg) if ($OnLog) { & $OnLog $msg } }

    switch ($Operacao) {
        "SFC" {
            & $log "=== Executando SFC /SCANNOW ==="
            $code = Invoke-IsaacProcessStream -FileName "sfc.exe" -Arguments "/scannow" -OnOutput $log
            & $log "SFC finalizado com código: $code"
        }
        "DISM_Check" {
            & $log "=== Executando DISM /CheckHealth ==="
            $code = Invoke-IsaacProcessStream -FileName "dism.exe" -Arguments "/Online /Cleanup-Image /CheckHealth" -OnOutput $log
            & $log "DISM CheckHealth finalizado (código $code)"
        }
        "DISM_Scan" {
            & $log "=== Executando DISM /ScanHealth ==="
            $code = Invoke-IsaacProcessStream -FileName "dism.exe" -Arguments "/Online /Cleanup-Image /ScanHealth" -OnOutput $log
            & $log "DISM ScanHealth finalizado (código $code)"
        }
        "DISM_Restore" {
            & $log "=== Executando DISM /RestoreHealth ==="
            $code = Invoke-IsaacProcessStream -FileName "dism.exe" -Arguments "/Online /Cleanup-Image /RestoreHealth" -OnOutput $log
            & $log "DISM RestoreHealth finalizado (código $code)"
        }
        "CHKDSK" {
            & $log "=== Executando CHKDSK $($env:SystemDrive) /scan ==="
            $code = Invoke-IsaacProcessStream -FileName "chkdsk.exe" -Arguments "$($env:SystemDrive) /scan" -OnOutput $log
            & $log "CHKDSK finalizado (código $code)"
        }
        "WinUpdateReset" {
            & $log "=== Reiniciando serviços Windows Update (wuauserv + bits) ==="
            foreach ($s in @("wuauserv", "bits")) {
                try { Stop-Service -Name $s -Force -ErrorAction Stop; & $log "[OK] $s parado." }
                catch { & $log "[WARN] Não foi possível parar $s." }
            }
            foreach ($s in @("bits", "wuauserv")) {
                try { Start-Service -Name $s -ErrorAction Stop; & $log "[OK] $s iniciado." }
                catch { & $log "[CRIT] Falha ao iniciar $s." }
            }
        }
        "FullRepair" {
            & $log "=== REPARO COMPLETO: SFC + DISM RestoreHealth + SFC ==="
            Invoke-IsaacWindowsRepair -Operacao "SFC" -OnLog $OnLog
            Invoke-IsaacWindowsRepair -Operacao "DISM_Restore" -OnLog $OnLog
            Invoke-IsaacWindowsRepair -Operacao "SFC" -OnLog $OnLog
            & $log "=== Reparo completo finalizado ==="
        }
    }
}

function Invoke-IsaacSupportAccount {
    param(
        [string]$Usuario = "nicolas",
        [string]$SenhaPlain = "d3xt3r!m0rg4n",
        [bool]$Administrador = $true,
        [bool]$SenhaNuncaExpira = $true
    )

    $logs = @()
    if (-not (Test-IsaacAdmin)) {
        return [PSCustomObject]@{ Sucesso = $false; Logs = @("Privilegios de Administrador são necessários para criar/alterar usuários locais.") }
    }

    try {
        $securePass = ConvertTo-SecureString $SenhaPlain -AsPlainText -Force
        $existente = Get-LocalUser -Name $Usuario -ErrorAction SilentlyContinue

        if ($existente) {
            Set-LocalUser -Name $Usuario -Password $securePass -ErrorAction Stop
            $logs += "[INFO] Conta '$Usuario' já existia; senha atualizada."
        } else {
            New-LocalUser -Name $Usuario -Password $securePass -Description "ISAAC // Support Account" -PasswordNeverExpires:$SenhaNuncaExpira -UserMayNotChangePassword:$false -ErrorAction Stop | Out-Null
            $logs += "[OK] Conta '$Usuario' criada com sucesso."
        }

        Set-LocalUser -Name $Usuario -PasswordNeverExpires $SenhaNuncaExpira -ErrorAction Stop
        Enable-LocalUser -Name $Usuario -ErrorAction Stop
        $logs += "[OK] Conta habilitada (Senha nunca expira: $SenhaNuncaExpira)."

        if ($Administrador) {
            $grupoAdmin = Get-LocalGroup | Where-Object { $_.SID.Value -eq "S-1-5-32-544" }
            if ($grupoAdmin) {
                $membro = Get-LocalGroupMember -Group $grupoAdmin.Name -ErrorAction SilentlyContinue | Where-Object { $_.Name -match "\\$Usuario$" }
                if (-not $membro) {
                    Add-LocalGroupMember -Group $grupoAdmin.Name -Member $Usuario -ErrorAction Stop
                    $logs += "[OK] Conta adicionada ao grupo '$($grupoAdmin.Name)'."
                } else {
                    $logs += "[OK] Conta já pertence ao grupo '$($grupoAdmin.Name)'."
                }
            }
        }

        return [PSCustomObject]@{ Sucesso = $true; Logs = $logs }
    } catch {
        $logs += "[CRITICO] $($_.Exception.Message)"
        return [PSCustomObject]@{ Sucesso = $false; Logs = $logs }
    }
}

# ============================================================
# 10. ORQUESTRADOR DE DIAGNÓSTICO COMPLETO (1-CLIQUE)
# ============================================================
function Invoke-IsaacFullDiagnosis {
    param(
        [scriptblock]$OnProgress
    )

    $inicio = Get-Date
    $notify = {
        param([int]$Pct, [string]$Etapa)
        if ($OnProgress) { & $OnProgress $Pct $Etapa }
    }

    & $notify 10 "Coletando informações de sistema, CPU, BIOS e segurança..."
    $sys = Get-IsaacSystemInfo

    & $notify 28 "Analisando memória RAM, módulos físicos e eventos..."
    $ram = Get-IsaacRamInfo

    & $notify 46 "Analisando armazenamento, saúde física e temporários..."
    $disk = Get-IsaacDiskInfo -IncludeTempScan

    & $notify 64 "Executando testes de rede (Gateway, Internet, DNS, Jitter, HTTPS)..."
    $net = Invoke-IsaacNetworkTest -QtdPings 4

    & $notify 80 "Verificando dispositivos com erro e drivers..."
    $drv = Get-IsaacDriversInfo

    & $notify 90 "Verificando serviços críticos e itens de inicialização..."
    $svc = Get-IsaacServicesInfo
    $st  = Get-IsaacStartupInfo

    $findings = @()

    # Firmware & Segurança
    if ($sys.ModoFirmware -eq "UEFI") {
        $findings += New-IsaacFinding "Firmware / Boot" "OK" "Inicialização em UEFI." 10
    } else {
        $findings += New-IsaacFinding "Firmware / Boot" "ATENCAO" "Sistema inicializado em $($sys.ModoFirmware)." 5
    }

    # Uptime
    if ($sys.UptimeDias -ge 30) {
        $findings += New-IsaacFinding "Uptime" "CRITICO" "$($sys.UptimeDias) dias sem reiniciar." 0
    } elseif ($sys.UptimeDias -ge 15) {
        $findings += New-IsaacFinding "Uptime" "ATENCAO" "$($sys.UptimeDias) dias sem reiniciar." 5
    } else {
        $findings += New-IsaacFinding "Uptime" "OK" "Uptime adequado ($($sys.UptimeTexto))." 10
    }

    # CPU
    if ($sys.CpuUsoPct -ge 90) {
        $findings += New-IsaacFinding "CPU" "CRITICO" "Uso de CPU muito elevado ($($sys.CpuUsoPct)%)." 0
    } elseif ($sys.CpuUsoPct -ge 75) {
        $findings += New-IsaacFinding "CPU" "ATENCAO" "Uso de CPU elevado ($($sys.CpuUsoPct)%)." 5
    } else {
        $findings += New-IsaacFinding "CPU" "OK" "Uso de CPU normal ($($sys.CpuUsoPct)%)." 10
    }

    # RAM
    if ($ram.Status -eq "CRITICO") {
        $findings += New-IsaacFinding "RAM" "CRITICO" "Memória disponível crítica ($($ram.LivreGB) GB livres de $($ram.TotalGB) GB)." 0
    } elseif ($ram.Status -eq "ATENCAO") {
        $findings += New-IsaacFinding "RAM" "ATENCAO" "Pouca memória disponível ($($ram.LivreGB) GB livres)." 5
    } else {
        $findings += New-IsaacFinding "RAM" "OK" "Memória adequada ($($ram.LivreGB) GB livres / $($ram.UsoPct)% em uso)." 10
    }

    # Discos Lógicos
    foreach ($u in $disk.Unidades) {
        if ($u.Status -eq "CRITICO") {
            $findings += New-IsaacFinding "Disco $($u.Unidade)" "CRITICO" "$($u.Unidade) com apenas $($u.LivrePct)% livre ($($u.LivreGB) GB)." 0
        } elseif ($u.Status -eq "ATENCAO") {
            $findings += New-IsaacFinding "Disco $($u.Unidade)" "ATENCAO" "$($u.Unidade) com espaço reduzido ($($u.LivrePct)% livre)." 5
        } else {
            $findings += New-IsaacFinding "Disco $($u.Unidade)" "OK" "$($u.Unidade) com espaço adequado ($($u.LivrePct)% livre)." 10
        }
    }

    # Temporários
    if ($null -ne $disk.TempGB -and $disk.TempGB -ge 10) {
        $findings += New-IsaacFinding "Temp Files" "ATENCAO" "$($disk.TempGB) GB em arquivos temporários." 5
    } elseif ($null -ne $disk.TempGB) {
        $findings += New-IsaacFinding "Temp Files" "OK" "$($disk.TempGB) GB em arquivos temporários." 10
    }

    # Rede
    $netPts = switch ($net.StatusFinal) { "OK" { 10 } "ATENCAO" { 5 } default { 0 } }
    $findings += New-IsaacFinding "Rede" $net.StatusFinal $net.Diagnostico $netPts

    # Drivers
    if ($drv.TotalErros -gt 0) {
        $findings += New-IsaacFinding "Drivers" "CRITICO" "$($drv.TotalErros) dispositivo(s) apresentando erro no sistema." 0
    } else {
        $findings += New-IsaacFinding "Drivers" "OK" "Nenhum dispositivo com erro encontrado." 10
    }

    # Serviços Importantes
    if ($svc.CriticosImp -gt 0) {
        $findings += New-IsaacFinding "Serviços" "CRITICO" "$($svc.CriticosImp) serviço(s) automático(s) importante(s) parado(s)." 0
    } else {
        $findings += New-IsaacFinding "Serviços" "OK" "Serviços críticos operacionais." 10
    }

    # Cálculo Health Score
    $totalPossivel = $findings.Count * 10
    $pontos = ($findings | Measure-Object -Property Pontuacao -Sum).Sum
    $score = if ($totalPossivel -gt 0) { [math]::Round(($pontos / $totalPossivel) * 100, 0) } else { 0 }

    $criticos = @($findings | Where-Object { $_.Status -eq "CRITICO" })
    $alertas  = @($findings | Where-Object { $_.Status -eq "ATENCAO" })
    $okItems  = @($findings | Where-Object { $_.Status -eq "OK" })

    $saudeStatus = if ($score -ge 85 -and $criticos.Count -eq 0) { "HEALTHY" } elseif ($score -ge 60 -and $criticos.Count -eq 0) { "ATTENTION" } else { "CRITICAL" }
    $veredito = if ($criticos.Count -gt 0) { "NECESSITA ATENÇÃO IMEDIATA" } elseif ($alertas.Count -gt 0) { "ATENÇÃO RECOMENDADA" } else { "COMPUTADOR SAUDÁVEL" }

    $duracao = (Get-Date) - $inicio
    & $notify 100 "Diagnóstico completo finalizado."

    return [PSCustomObject]@{
        ExecutadoEm     = (Get-Date).ToString("dd/MM/yyyy HH:mm:ss")
        DuracaoSegundos = [math]::Round($duracao.TotalSeconds, 1)
        HealthScore     = $score
        HealthStatus    = $saudeStatus
        Veredito        = $veredito
        ContagemOK      = $okItems.Count
        ContagemWarn    = $alertas.Count
        ContagemCrit    = $criticos.Count
        Findings        = $findings
        Sistema         = $sys
        RAM             = $ram
        Disco           = $disk
        Rede            = $net
        Drivers         = $drv
        Servicos        = $svc
        Startup         = $st
    }
}
