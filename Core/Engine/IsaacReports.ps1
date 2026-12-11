# ============================================================
# ISAAC // REPORT & INVENTORY EXPORT ENGINE
# PowerShell 5.1+
# Gera relatórios HTML, JSON, TXT e Inventário de máquina
# ============================================================

function Ensure-IsaacReportDir {
    param([string]$BaseDir)
    $dir = Join-Path $BaseDir "Reports"
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    return $dir
}

function Export-IsaacInventoryFile {
    param(
        [Parameter(Mandatory)]$Sistema,
        [string]$OutputDir,
        [switch]$AlsoSaveToCRoot
    )

    if (-not $OutputDir) {
        $OutputDir = "C:\"
    } elseif (-not (Test-Path $OutputDir)) {
        New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
    }

    $fileName = "identificacao-$($Sistema.Host).txt"
    $filePath = Join-Path $OutputDir $fileName

    $conteudo = @"
============================================================
ISAAC // SYSTEM IDENTIFICATION & INVENTORY
============================================================
Nome do computador : $($Sistema.Host)
Usuário logado     : $($Sistema.Usuario)
Fabricante         : $($Sistema.Fabricante)
Modelo             : $($Sistema.Modelo)
Número de série    : $($Sistema.Serial)
Placa-mãe          : $($Sistema.PlacaMae)
BIOS               : $($Sistema.BiosFabricante) $($Sistema.BiosVersao) ($($Sistema.BiosData))
Firmware / Boot    : $($Sistema.ModoFirmware) | Secure Boot: $($Sistema.SecureBoot) | TPM: $($Sistema.TPM.Resumo)
Sistema Operacional: $($Sistema.SO) ($($Sistema.Arquitetura) - Build $($Sistema.BuildSO))
Data Instalação    : $($Sistema.DataInstalacao)
Último Boot        : $($Sistema.UltimoBoot) ($($Sistema.UptimeTexto))
Processador        : $($Sistema.CpuNome) ($($Sistema.CpuNucleos)C/$($Sistema.CpuThreads)T)
Data da Coleta     : $($Sistema.ColetadoEm)
============================================================
"@

    [System.IO.File]::WriteAllText($filePath, $conteudo, [System.Text.UTF8Encoding]::new($true))

    if ($AlsoSaveToCRoot) {
        $cPath = "C:\$fileName"
        try {
            [System.IO.File]::WriteAllText($cPath, $conteudo, [System.Text.UTF8Encoding]::new($true))
        } catch {}
    }

    return $filePath
}

function Export-IsaacJsonReport {
    param(
        [Parameter(Mandatory)]$Diagnostico,
        [Parameter(Mandatory)][string]$OutputDir
    )

    if (-not (Test-Path $OutputDir)) { New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null }
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $path = Join-Path $OutputDir "ISAAC-Report-$($Diagnostico.Sistema.Host)-$stamp.json"
    $json = $Diagnostico | ConvertTo-Json -Depth 6
    [System.IO.File]::WriteAllText($path, $json, [System.Text.UTF8Encoding]::new($true))
    return $path
}

function Export-IsaacTxtReport {
    param(
        [Parameter(Mandatory)]$Diagnostico,
        [Parameter(Mandatory)][string]$OutputDir
    )

    if (-not (Test-Path $OutputDir)) { New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null }
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $path = Join-Path $OutputDir "ISAAC-Report-$($Diagnostico.Sistema.Host)-$stamp.txt"

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("==================================================================")
    [void]$sb.AppendLine("  ISAAC // RELATÓRIO TÉCNICO DE DIAGNÓSTICO")
    [void]$sb.AppendLine("==================================================================")
    [void]$sb.AppendLine("Host          : $($Diagnostico.Sistema.Host)")
    [void]$sb.AppendLine("Usuário       : $($Diagnostico.Sistema.Usuario)")
    [void]$sb.AppendLine("Data/Hora     : $($Diagnostico.ExecutadoEm) (Duração: $($Diagnostico.DuracaoSegundos)s)")
    [void]$sb.AppendLine("SO            : $($Diagnostico.Sistema.SO) Build $($Diagnostico.Sistema.BuildSO)")
    [void]$sb.AppendLine("Equipamento   : $($Diagnostico.Sistema.Fabricante) $($Diagnostico.Sistema.Modelo) (S/N: $($Diagnostico.Sistema.Serial))")
    [void]$sb.AppendLine("CPU           : $($Diagnostico.Sistema.CpuNome) | Uso: $($Diagnostico.Sistema.CpuUsoPct)%")
    [void]$sb.AppendLine("RAM           : $($Diagnostico.RAM.UsadaGB) GB / $($Diagnostico.RAM.TotalGB) GB ($($Diagnostico.RAM.UsoPct)% em uso)")
    [void]$sb.AppendLine("------------------------------------------------------------------")
    [void]$sb.AppendLine("HEALTH SCORE  : $($Diagnostico.HealthScore) / 100 ($($Diagnostico.HealthStatus))")
    [void]$sb.AppendLine("VEREDITO      : $($Diagnostico.Veredito)")
    [void]$sb.AppendLine("RESUMO        : OK=$($Diagnostico.ContagemOK) | ATENÇÃO=$($Diagnostico.ContagemWarn) | CRÍTICO=$($Diagnostico.ContagemCrit)")
    [void]$sb.AppendLine("------------------------------------------------------------------")
    [void]$sb.AppendLine("ACHADOS:")
    foreach ($f in $Diagnostico.Findings) {
        [void]$sb.AppendLine(("  [{0,-7}] {1,-16} -> {2}" -f $f.Status, $f.Categoria, $f.Mensagem))
        if ($f.AcaoRecomendada) {
            [void]$sb.AppendLine(("            Ação: {0}" -f $f.AcaoRecomendada))
        }
    }
    [void]$sb.AppendLine("------------------------------------------------------------------")
    [void]$sb.AppendLine("UNIDADES DE ARMAZENAMENTO:")
    foreach ($u in $Diagnostico.Disco.Unidades) {
        [void]$sb.AppendLine(("  {0} ({1}) : {2} GB livres de {3} GB ({4}% livre) [{5}]" -f $u.Unidade, $u.Rotulo, $u.LivreGB, $u.TotalGB, $u.LivrePct, $u.Status))
    }
    [void]$sb.AppendLine("------------------------------------------------------------------")
    [void]$sb.AppendLine("REDE:")
    [void]$sb.AppendLine("  Status      : $($Diagnostico.Rede.StatusFinal) - $($Diagnostico.Rede.Diagnostico)")
    [void]$sb.AppendLine("  Gateway     : $($Diagnostico.Rede.Gateway.Gateway) ($($Diagnostico.Rede.Gateway.MediaMs) ms / Perda $($Diagnostico.Rede.Gateway.PerdaPct)%)")
    [void]$sb.AppendLine("  Internet    : $($Diagnostico.Rede.Internet.MediaMs) ms / Perda $($Diagnostico.Rede.Internet.PerdaPct)%")
    [void]$sb.AppendLine("  DNS         : $($Diagnostico.Rede.DNS.MediaMs) ms | Jitter: $($Diagnostico.Rede.Jitter.JitterMs) ms | HTTPS: HTTP $($Diagnostico.Rede.HTTPS.Codigo)")
    [void]$sb.AppendLine("==================================================================")

    [System.IO.File]::WriteAllText($path, $sb.ToString(), [System.Text.UTF8Encoding]::new($true))
    return $path
}

function Export-IsaacHtmlReport {
    param(
        [Parameter(Mandatory)]$Diagnostico,
        [Parameter(Mandatory)][string]$OutputDir
    )

    if (-not (Test-Path $OutputDir)) { New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null }
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $path = Join-Path $OutputDir "ISAAC-Report-$($Diagnostico.Sistema.Host)-$stamp.html"

    Add-Type -AssemblyName System.Web -ErrorAction SilentlyContinue
    $enc = {
        param([string]$s)
        if ([string]::IsNullOrEmpty($s)) { return "-" }
        return [System.Net.WebUtility]::HtmlEncode($s)
    }

    $scoreColor = if ($Diagnostico.HealthScore -ge 85 -and $Diagnostico.ContagemCrit -eq 0) { "#10b981" } elseif ($Diagnostico.HealthScore -ge 60 -and $Diagnostico.ContagemCrit -eq 0) { "#f59e0b" } else { "#ef4444" }

    $findingsRows = ""
    foreach ($f in $Diagnostico.Findings) {
        $badgeCls = switch ($f.Status) { "OK" { "ok" } "ATENCAO" { "warn" } "CRITICO" { "crit" } default { "info" } }
        $acaoHtml = if ($f.AcaoRecomendada) { & $enc $f.AcaoRecomendada } else { "-" }
        $findingsRows += "<tr><td><span class='badge $badgeCls'>$(& $enc $f.Status)</span></td><td><strong>$(& $enc $f.Categoria)</strong></td><td>$(& $enc $f.Mensagem)</td><td>$acaoHtml</td></tr>`n"
    }

    $diskRows = ""
    foreach ($u in $Diagnostico.Disco.Unidades) {
        $badgeCls = switch ($u.Status) { "OK" { "ok" } "ATENCAO" { "warn" } default { "crit" } }
        $diskRows += "<tr><td><strong>$(& $enc $u.Unidade)</strong> ($(& $enc $u.Rotulo))</td><td>$($u.TotalGB) GB</td><td>$($u.UsadoGB) GB</td><td>$($u.LivreGB) GB ($($u.LivrePct)%)</td><td><span class='badge $badgeCls'>$($u.Status)</span></td></tr>`n"
    }

    $ramModRows = ""
    foreach ($m in $Diagnostico.RAM.Modulos) {
        $ramModRows += "<tr><td>#$($m.Indice)</td><td>$(& $enc $m.Slot)</td><td>$($m.CapacidadeGB) GB</td><td>$(& $enc $m.Fabricante)</td><td>$(& $enc $m.PartNumber)</td><td>$(& $enc $m.Velocidade)</td></tr>`n"
    }

    $sys = $Diagnostico.Sistema
    $ram = $Diagnostico.RAM
    $net = $Diagnostico.Rede

    $html = @"
<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>ISAAC // Relatório de Diagnóstico - $(& $enc $sys.Host)</title>
<style>
  :root { --bg: #0b1020; --card: #121a2f; --border: #233054; --text: #e2e8f0; --muted: #94a3b8; --cyan: #00e5ff; --magenta: #d946ef; }
  * { box-sizing: border-box; font-family: 'Segoe UI', Roboto, Arial, sans-serif; }
  body { margin: 0; padding: 24px; background: var(--bg); color: var(--text); }
  .container { max-width: 1120px; margin: 0 auto; }
  .header { display: flex; justify-content: space-between; align-items: center; background: var(--card); border: 1px solid var(--border); border-left: 4px solid var(--cyan); border-radius: 10px; padding: 20px 24px; margin-bottom: 20px; }
  .brand h1 { margin: 0; font-size: 22px; color: var(--cyan); letter-spacing: 1px; }
  .brand p { margin: 4px 0 0; color: var(--muted); font-size: 13px; }
  .score-box { text-align: right; }
  .score-val { font-size: 36px; font-weight: 800; color: $scoreColor; line-height: 1; }
  .score-lbl { font-size: 12px; color: var(--muted); margin-top: 4px; text-transform: uppercase; letter-spacing: 1px; }
  .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); gap: 14px; margin-bottom: 20px; }
  .card { background: var(--card); border: 1px solid var(--border); border-radius: 10px; padding: 16px; }
  .card h3 { margin: 0 0 10px; font-size: 12px; text-transform: uppercase; letter-spacing: 1px; color: var(--cyan); }
  .kv { font-size: 13px; margin: 5px 0; color: var(--text); }
  .kv span { color: var(--muted); }
  h2.sec { font-size: 15px; color: var(--cyan); text-transform: uppercase; letter-spacing: 1px; margin: 22px 0 10px; border-bottom: 1px solid var(--border); padding-bottom: 6px; }
  table { width: 100%; border-collapse: collapse; background: var(--card); border: 1px solid var(--border); border-radius: 10px; overflow: hidden; margin-bottom: 18px; font-size: 13px; }
  th { background: #182340; color: var(--cyan); text-align: left; padding: 10px 12px; font-weight: 600; font-size: 12px; text-transform: uppercase; }
  td { padding: 10px 12px; border-top: 1px solid var(--border); vertical-align: top; }
  .badge { display: inline-block; padding: 3px 8px; border-radius: 999px; font-size: 11px; font-weight: 700; }
  .ok { background: rgba(16,185,129,0.15); color: #34d399; border: 1px solid rgba(16,185,129,0.35); }
  .warn { background: rgba(245,158,11,0.15); color: #fbbf24; border: 1px solid rgba(245,158,11,0.35); }
  .crit { background: rgba(239,68,68,0.15); color: #f87171; border: 1px solid rgba(239,68,68,0.35); }
  .info { background: rgba(0,229,255,0.12); color: #38bdf8; border: 1px solid rgba(0,229,255,0.3); }
  .footer { text-align: center; color: var(--muted); font-size: 12px; margin-top: 24px; }
  @media print { body { background: #fff; color: #111; } .card, table, .header { background: #fff; border-color: #ccc; } th { background: #f1f5f9; color: #0f172a; } }
</style>
</head>
<body>
<div class="container">
  <div class="header">
    <div class="brand">
      <h1>ISAAC // RELATÓRIO DE DIAGNÓSTICO AUTOMATIZADO</h1>
      <p>Host: <strong>$(& $enc $sys.Host)</strong> &bull; Usuário: <strong>$(& $enc $sys.Usuario)</strong> &bull; Coletado em: $($Diagnostico.ExecutadoEm) &bull; Tempo: $($Diagnostico.DuracaoSegundos)s</p>
    </div>
    <div class="score-box">
      <div class="score-val">$($Diagnostico.HealthScore) / 100</div>
      <div class="score-lbl">$($Diagnostico.HealthStatus) &bull; $(& $enc $Diagnostico.Veredito)</div>
    </div>
  </div>

  <div class="grid">
    <div class="card">
      <h3>Identificação</h3>
      <div class="kv"><span>Fabricante:</span> $(& $enc $sys.Fabricante)</div>
      <div class="kv"><span>Modelo:</span> $(& $enc $sys.Modelo)</div>
      <div class="kv"><span>Serial:</span> $(& $enc $sys.Serial)</div>
      <div class="kv"><span>SO:</span> $(& $enc $sys.SO) (Build $($sys.BuildSO))</div>
    </div>
    <div class="card">
      <h3>CPU &amp; Firmware</h3>
      <div class="kv"><span>CPU:</span> $(& $enc $sys.CpuNome)</div>
      <div class="kv"><span>Uso Atual:</span> $($sys.CpuUsoPct)% ($($sys.CpuNucleos)C / $($sys.CpuThreads)T)</div>
      <div class="kv"><span>Boot / Secure Boot:</span> $($sys.ModoFirmware) / $($sys.SecureBoot)</div>
      <div class="kv"><span>TPM / Uptime:</span> $($sys.TPM.Resumo) / $($sys.UptimeTexto)</div>
    </div>
    <div class="card">
      <h3>Memória RAM</h3>
      <div class="kv"><span>Total:</span> $($ram.TotalGB) GB ($($ram.QtdModulos) módulos)</div>
      <div class="kv"><span>Em uso:</span> $($ram.UsadaGB) GB ($($ram.UsoPct)%)</div>
      <div class="kv"><span>Disponível:</span> $($ram.LivreGB) GB</div>
      <div class="kv"><span>Eventos 7d:</span> $($ram.Eventos.Count)</div>
    </div>
    <div class="card">
      <h3>Rede &amp; Conectividade</h3>
      <div class="kv"><span>Veredito:</span> $(& $enc $net.StatusFinal)</div>
      <div class="kv"><span>Gateway:</span> $(& $enc $net.Gateway.Gateway) ($($net.Gateway.MediaMs) ms)</div>
      <div class="kv"><span>Internet / Jitter:</span> $($net.Internet.MediaMs) ms / $($net.Jitter.JitterMs) ms</div>
      <div class="kv"><span>DNS / HTTPS:</span> $($net.DNS.MediaMs) ms / HTTP $($net.HTTPS.Codigo)</div>
    </div>
  </div>

  <h2 class="sec">Resultados e Ações Recomendadas (OK: $($Diagnostico.ContagemOK) | Atenção: $($Diagnostico.ContagemWarn) | Crítico: $($Diagnostico.ContagemCrit))</h2>
  <table>
    <thead><tr><th style="width:100px">Status</th><th style="width:160px">Categoria</th><th>Diagnóstico</th><th>Ação Recomendada</th></tr></thead>
    <tbody>$findingsRows</tbody>
  </table>

  <h2 class="sec">Unidades de Armazenamento (Temporários: $($Diagnostico.Disco.TempGB) GB | Lixeira: $($Diagnostico.Disco.LixeiraGB) GB)</h2>
  <table>
    <thead><tr><th>Unidade</th><th>Total</th><th>Usado</th><th>Livre</th><th>Status</th></tr></thead>
    <tbody>$diskRows</tbody>
  </table>

  <h2 class="sec">Módulos Físicos de Memória RAM</h2>
  <table>
    <thead><tr><th>#</th><th>Slot</th><th>Capacidade</th><th>Fabricante</th><th>Part Number</th><th>Velocidade</th></tr></thead>
    <tbody>$ramModRows</tbody>
  </table>

  <div class="footer">Gerado automaticamente por ISAAC v$($Script:IsaacEngineVersion) &bull; SOLUPT IT Support Automation</div>
</div>
</body>
</html>
"@

    [System.IO.File]::WriteAllText($path, $html, [System.Text.UTF8Encoding]::new($true))
    return $path
}
