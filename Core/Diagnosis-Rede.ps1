# ============================================================
# SOLUPT // DIAGNOSIS TOOLKIT
# NETWORK ANALYSIS & CONNECTIVITY HEALTH MONITORING
# PowerShell 5.1+
# ============================================================

Clear-Host

$ErrorActionPreference = "SilentlyContinue"

# ============================================================
# CONFIGURACOES
# ============================================================

$QuantidadePings = 20

$DestinosInternet = @(
    "1.1.1.1",
    "8.8.8.8"
)

$DominiosTeste = @(
    "google.com",
    "cloudflare.com"
)

$DNSTestes = @(
    "1.1.1.1",
    "8.8.8.8"
)

# ============================================================
# INTERFACE
# ============================================================

function Mostrar-Banner {

    Write-Host @"
███╗   ██╗███████╗████████╗██╗    ██╗ ██████╗ ██████╗ ██╗  ██╗
████╗  ██║██╔════╝╚══██╔══╝██║    ██║██╔═══██╗██╔══██╗██║ ██╔╝
██╔██╗ ██║█████╗     ██║   ██║ █╗ ██║██║   ██║██████╔╝█████╔╝ 
██║╚██╗██║██╔══╝     ██║   ██║███╗██║██║   ██║██╔══██╗██╔═██╗ 
██║ ╚████║███████╗   ██║   ╚███╔███╔╝╚██████╔╝██║  ██║██║  ██╗
╚═╝  ╚═══╝╚══════╝   ╚═╝    ╚══╝╚══╝  ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝
"@ -ForegroundColor Cyan
    Write-Host "        NETWORK DIAGNOSTICS & CONNECTIVITY ANALYSIS" -ForegroundColor Cyan
Write-Host "        ISAAC // NETWORK DIAGNOSTICS :: ONLINE" -ForegroundColor DarkCyan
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
    Write-Host $Titulo -ForegroundColor Cyan -NoNewline

    $espacos = 57 - $Titulo.Length

    if ($espacos -lt 0) {
        $espacos = 0
    }

    Write-Host (" " * $espacos) -NoNewline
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

        "EXCELENTE" {

            Write-Host "  [ " -ForegroundColor DarkCyan -NoNewline
            Write-Host "EXCEL" -ForegroundColor Green -NoNewline
            Write-Host "  ] " -ForegroundColor DarkCyan -NoNewline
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
# BANNER
# ============================================================

Mostrar-Banner

# ============================================================
# 1 - INFORMACOES DE REDE
# ============================================================

function Obter-InformacoesRede {

    Mostrar-Cabecalho "01 // CONFIGURACAO DE REDE"

    $configuracoes = Get-NetIPConfiguration |
        Where-Object {
            $_.IPv4DefaultGateway -ne $null
        } |
        Select-Object -First 1

    if ($null -eq $configuracoes) {

        Mostrar-Status "CRITICO" "Nenhum adaptador com gateway configurado."

        return [PSCustomObject]@{
            Sucesso = $false
            IP = $null
            Gateway = $null
            DNS = @()
            Adaptador = $null
        }
    }

    $adaptador = Get-NetAdapter |
        Where-Object {
            $_.ifIndex -eq $configuracoes.InterfaceIndex
        }

    $ip = $configuracoes.IPv4Address.IPAddress
    $gateway = $configuracoes.IPv4DefaultGateway.NextHop
    $dns = $configuracoes.DNSServer.ServerAddresses

    Write-Host ""
    Write-Host "ADAPTADOR   : $($adaptador.Name)"
    Write-Host "DESCRICAO   : $($adaptador.InterfaceDescription)"
    Write-Host "STATUS      : $($adaptador.Status)"
    Write-Host "VELOCIDADE  : $($adaptador.LinkSpeed)"
    Write-Host "IP          : $ip"
    Write-Host "GATEWAY     : $gateway"
    Write-Host "DNS         : $($dns -join ', ')"

    if ($ip -like "169.254.*") {

        Mostrar-Status "CRITICO" "Configuracao IP invalida / APIPA detectado."

        return [PSCustomObject]@{
            Sucesso = $false
            IP = $ip
            Gateway = $gateway
            DNS = $dns
            Adaptador = $adaptador
        }
    }

    Mostrar-Status "OK" "Configuracao IP valida."

    return [PSCustomObject]@{
        Sucesso = $true
        IP = $ip
        Gateway = $gateway
        DNS = $dns
        Adaptador = $adaptador
    }
}

# ============================================================
# 2 - TESTE DO GATEWAY
# ============================================================

function Testar-Gateway {

    param(
        [string]$Gateway
    )

    Mostrar-Cabecalho "02 // TESTE DO GATEWAY"

    if ([string]::IsNullOrWhiteSpace($Gateway)) {

        Mostrar-Status "CRITICO" "Gateway nao encontrado."

        return [PSCustomObject]@{
            Status = "CRITICO"
            Perda = 100
            Media = 0
        }
    }

    Write-Host "DESTINO : $Gateway"
    Write-Host "PACOTES : $QuantidadePings"
    Write-Host ""

    $ping = Test-Connection `
        -ComputerName $Gateway `
        -Count $QuantidadePings

    if ($null -eq $ping -or $ping.Count -eq 0) {

        Mostrar-Status "CRITICO" "Gateway sem resposta."

        return [PSCustomObject]@{
            Status = "CRITICO"
            Perda = 100
            Media = 0
        }
    }

    $recebidos = $ping.Count
    $perdidos = $QuantidadePings - $recebidos

    $perda = [math]::Round(
        ($perdidos / $QuantidadePings) * 100,
        1
    )

    $media = [math]::Round(
        ($ping | Measure-Object ResponseTime -Average).Average,
        2
    )

    $minimo = ($ping | Measure-Object ResponseTime -Minimum).Minimum
    $maximo = ($ping | Measure-Object ResponseTime -Maximum).Maximum

    Write-Host "ENVIADOS   : $QuantidadePings"
    Write-Host "RECEBIDOS  : $recebidos"
    Write-Host "PERDIDOS   : $perdidos"
    Write-Host "PERDA      : $perda%"
    Write-Host "MINIMO     : $minimo ms"
    Write-Host "MEDIA      : $media ms"
    Write-Host "MAXIMO     : $maximo ms"

    if ($perda -eq 0) {
        $status = "OK"
    }
    elseif ($perda -lt 10) {
        $status = "ATENCAO"
    }
    else {
        $status = "CRITICO"
    }

    Mostrar-Status "INFO" "Gateway: $status"

    return [PSCustomObject]@{
        Status = $status
        Perda = $perda
        Media = $media
        Minimo = $minimo
        Maximo = $maximo
    }
}

# ============================================================
# 3 - TESTE DE INTERNET
# ============================================================

function Testar-Internet {

    Mostrar-Cabecalho "03 // TESTE DE INTERNET"

    $todosResultados = @()

    foreach ($destino in $DestinosInternet) {

        Write-Host ""
        Write-Host "TESTANDO : $destino" -ForegroundColor Cyan

        $ping = Test-Connection `
            -ComputerName $destino `
            -Count $QuantidadePings

        if ($null -eq $ping -or $ping.Count -eq 0) {

            Mostrar-Status "CRITICO" "$destino sem resposta."

            continue
        }

        $recebidos = $ping.Count
        $perdidos = $QuantidadePings - $recebidos

        $perda = [math]::Round(
            ($perdidos / $QuantidadePings) * 100,
            1
        )

        $media = [math]::Round(
            ($ping | Measure-Object ResponseTime -Average).Average,
            2
        )

        Write-Host "Perda : $perda%"
        Write-Host "Media : $media ms"

        $todosResultados += $ping
    }

    if ($todosResultados.Count -eq 0) {

        Mostrar-Status "CRITICO" "Nenhum destino externo respondeu."

        return [PSCustomObject]@{
            Status = "CRITICO"
            Perda = 100
            Media = 0
        }
    }

    $totalPacotes = $QuantidadePings * $DestinosInternet.Count
    $recebidosTotal = $todosResultados.Count

    $perdaTotal = [math]::Round(
        (($totalPacotes - $recebidosTotal) / $totalPacotes) * 100,
        1
    )

    $mediaTotal = [math]::Round(
        ($todosResultados | Measure-Object ResponseTime -Average).Average,
        2
    )

    Write-Host ""
    Write-Host "RESULTADO GERAL" -ForegroundColor Magenta
    Write-Host "Perda total     : $perdaTotal%"
    Write-Host "Latencia media  : $mediaTotal ms"

    if ($perdaTotal -eq 0 -and $mediaTotal -lt 50) {
        $status = "EXCELENTE"
    }
    elseif ($perdaTotal -lt 5 -and $mediaTotal -lt 100) {
        $status = "OK"
    }
    elseif ($perdaTotal -lt 10 -and $mediaTotal -lt 150) {
        $status = "ATENCAO"
    }
    else {
        $status = "CRITICO"
    }

    Mostrar-Status $status "Qualidade da Internet: $status"

    return [PSCustomObject]@{
        Status = $status
        Perda = $perdaTotal
        Media = $mediaTotal
    }
}

# ============================================================
# 4 - TESTE DE DNS
# ============================================================

function Testar-DNS {

    Mostrar-Cabecalho "04 // TESTE DE DNS"

    $falhas = 0
    $tempos = @()

    foreach ($dominio in $DominiosTeste) {

        $inicio = Get-Date

        $resultado = Resolve-DnsName `
            -Name $dominio `
            -ErrorAction SilentlyContinue

        $fim = Get-Date

        $tempo = ($fim - $inicio).TotalMilliseconds

        if ($resultado) {

            $tempoArredondado = [math]::Round($tempo, 2)

            $tempos += $tempo

            Write-Host "$dominio -> " -ForegroundColor Cyan -NoNewline
            Write-Host "OK" -ForegroundColor Green -NoNewline
            Write-Host " ($tempoArredondado ms)"
        }
        else {

            Write-Host "$dominio -> " -ForegroundColor Cyan -NoNewline
            Write-Host "FALHA" -ForegroundColor Red

            $falhas++
        }
    }

    Write-Host ""
    Write-Host "TESTANDO DNS EXTERNOS..." -ForegroundColor Magenta

    foreach ($dns in $DNSTestes) {

        $resultado = Resolve-DnsName `
            -Name "google.com" `
            -Server $dns `
            -ErrorAction SilentlyContinue

        if ($resultado) {

            Write-Host "$dns -> " -ForegroundColor Cyan -NoNewline
            Write-Host "OK" -ForegroundColor Green
        }
        else {

            Write-Host "$dns -> " -ForegroundColor Cyan -NoNewline
            Write-Host "FALHA" -ForegroundColor Red
        }
    }

    if ($falhas -eq 0) {

        Mostrar-Status "OK" "Resolucao DNS funcionando."

        if ($tempos.Count -gt 0) {

            $mediaDNS = [math]::Round(
                ($tempos | Measure-Object -Average).Average,
                2
            )

            Write-Host "Tempo medio DNS : $mediaDNS ms"
        }

        $status = "OK"
    }
    else {

        Mostrar-Status "CRITICO" "Falhas de resolucao DNS detectadas."

        $status = "CRITICO"
    }

    return [PSCustomObject]@{
        Status = $status
    }
}

# ============================================================
# 5 - LATENCIA E JITTER
# ============================================================

function Testar-Jitter {

    param(
        [string]$Destino
    )

    Mostrar-Cabecalho "05 // LATENCIA E JITTER"

    Write-Host "DESTINO : $Destino"
    Write-Host "PACOTES : $QuantidadePings"
    Write-Host ""

    $ping = Test-Connection `
        -ComputerName $Destino `
        -Count $QuantidadePings

    if ($null -eq $ping -or $ping.Count -lt 2) {

        Mostrar-Status "CRITICO" "Nao foi possivel medir o jitter."

        return [PSCustomObject]@{
            Status = "CRITICO"
            Jitter = 0
        }
    }

    $tempos = @()

    foreach ($resposta in $ping) {

        $tempos += [double]$resposta.ResponseTime
    }

    $diferencas = @()

    for ($i = 1; $i -lt $tempos.Count; $i++) {

        $diferenca = [math]::Abs(
            $tempos[$i] - $tempos[$i - 1]
        )

        $diferencas += $diferenca
    }

    $jitter = [math]::Round(
        ($diferencas | Measure-Object -Average).Average,
        2
    )

    $media = [math]::Round(
        ($tempos | Measure-Object -Average).Average,
        2
    )

    Write-Host "Latencia media : $media ms"
    Write-Host "Jitter         : $jitter ms"

    if ($jitter -lt 5) {
        $status = "EXCELENTE"
    }
    elseif ($jitter -lt 15) {
        $status = "OK"
    }
    elseif ($jitter -lt 30) {
        $status = "ATENCAO"
    }
    else {
        $status = "CRITICO"
    }

    Mostrar-Status $status "Qualidade do jitter: $status"

    return [PSCustomObject]@{
        Status = $status
        Jitter = $jitter
        Media = $media
    }
}

# ============================================================
# 6 - ANALISE DE ROTA
# ============================================================

function Testar-Rota {

    Mostrar-Cabecalho "06 // ANALISE DE ROTA"

    Write-Host "DESTINO : 1.1.1.1"
    Write-Host ""

    $resultado = Test-NetConnection `
        -ComputerName "1.1.1.1" `
        -TraceRoute `
        -WarningAction SilentlyContinue

    if ($null -eq $resultado.TraceRoute) {

        Mostrar-Status "ATENCAO" "TRACERT nao disponivel."

        return [PSCustomObject]@{
            Status = "ATENCAO"
        }
    }

    $contador = 1

    foreach ($salto in $resultado.TraceRoute) {

        Write-Host (
            "{0,2} -> {1}" -f `
            $contador,
            $salto
        )

        $contador++
    }

    Mostrar-Status "OK" "Analise de rota concluida."

    return [PSCustomObject]@{
        Status = "OK"
    }
}

# ============================================================
# 7 - TESTE HTTPS
# ============================================================

function Testar-HTTPS {

    Mostrar-Cabecalho "07 // TESTE HTTPS"

    try {

        $inicio = Get-Date

        $resposta = Invoke-WebRequest `
            -Uri "https://www.google.com" `
            -Method Head `
            -UseBasicParsing `
            -TimeoutSec 10

        $fim = Get-Date

        $tempo = [math]::Round(
            ($fim - $inicio).TotalMilliseconds,
            2
        )

        Write-Host "Codigo HTTP : $($resposta.StatusCode)"
        Write-Host "Tempo       : $tempo ms"

        if ($resposta.StatusCode -ge 200 -and
            $resposta.StatusCode -lt 400) {

            Mostrar-Status "OK" "Conexao HTTPS funcionando."

            return "OK"
        }
    }
    catch {

        Mostrar-Status "CRITICO" "Falha na conexao HTTPS."

        return "CRITICO"
    }

    Mostrar-Status "ATENCAO" "HTTPS respondeu de forma inesperada."

    return "ATENCAO"
}

# ============================================================
# 8 - DIAGNOSTICO FINAL
# ============================================================

function Gerar-Diagnostico {

    param(
        $Rede,
        $Gateway,
        $Internet,
        $DNS,
        $Jitter,
        $Rota,
        $HTTPS
    )

    Mostrar-Cabecalho "08 // DIAGNOSTICO FINAL"

    if (-not $Rede.Sucesso) {

        Mostrar-Status `
            "CRITICO" `
            "Problema na configuracao de rede."

        Write-Host ""
        Write-Host "VERIFIQUE:" -ForegroundColor Magenta
        Write-Host "- Adaptador"
        Write-Host "- Cabo/Wi-Fi"
        Write-Host "- DHCP"
        Write-Host "- Endereco IP"

        return "CRITICO"
    }

    if ($Gateway.Status -eq "CRITICO") {

        Mostrar-Status `
            "CRITICO" `
            "Problema na comunicacao com a rede local."

        Write-Host ""
        Write-Host "O computador nao consegue comunicar" 
        Write-Host "corretamente com o gateway."

        return "CRITICO"
    }

    if ($DNS.Status -eq "CRITICO" -and
        $Internet.Status -ne "CRITICO") {

        Mostrar-Status `
            "ATENCAO" `
            "Possivel problema de DNS."

        Write-Host ""
        Write-Host "A conectividade IP funciona,"
        Write-Host "mas a resolucao de nomes apresenta falha."

        return "ATENCAO"
    }

    if ($Internet.Status -eq "CRITICO") {

        Mostrar-Status `
            "CRITICO" `
            "Possivel problema com Internet / ISP."

        Write-Host ""
        Write-Host "O gateway responde, mas os destinos externos"
        Write-Host "nao estao respondendo corretamente."

        return "CRITICO"
    }

    if ($Jitter.Status -eq "CRITICO") {

        Mostrar-Status `
            "CRITICO" `
            "Conexao instavel."

        Write-Host ""
        Write-Host "Foi identificado jitter elevado."

        return "CRITICO"
    }

    if ($Jitter.Status -eq "ATENCAO") {

        Mostrar-Status `
            "ATENCAO" `
            "Conexao com instabilidade."

        Write-Host ""
        Write-Host "Existe variacao consideravel na latencia."

        return "ATENCAO"
    }

    if ($HTTPS -eq "CRITICO" -and
        $Internet.Status -ne "CRITICO") {

        Mostrar-Status `
            "ATENCAO" `
            "Internet funcionando, mas HTTPS apresenta falha."

        Write-Host ""
        Write-Host "VERIFIQUE:" -ForegroundColor Magenta
        Write-Host "- Proxy"
        Write-Host "- Firewall"
        Write-Host "- Inspecao SSL"
        Write-Host "- Antivirus"

        return "ATENCAO"
    }

    Mostrar-Status `
        "OK" `
        "Rede saudavel."

    Write-Host ""
    Write-Host "Nao foram encontrados problemas significativos."

    return "OK"
}

# ============================================================
# EXECUCAO
# ============================================================

$rede = Obter-InformacoesRede

$gateway = Testar-Gateway `
    -Gateway $rede.Gateway

$internet = Testar-Internet

$dns = Testar-DNS

$jitter = Testar-Jitter `
    -Destino "1.1.1.1"

$rota = Testar-Rota

$https = Testar-HTTPS

$diagnostico = Gerar-Diagnostico `
    -Rede $rede `
    -Gateway $gateway `
    -Internet $internet `
    -DNS $dns `
    -Jitter $jitter `
    -Rota $rota `
    -HTTPS $https

# ============================================================
# RESUMO
# ============================================================

Mostrar-Cabecalho "RESUMO DA ANALISE"

Write-Host ""

Mostrar-Status `
    $(if ($rede.Sucesso) { "OK" } else { "CRITICO" }) `
    "Adaptador"

Mostrar-Status `
    $gateway.Status `
    "Gateway"

Mostrar-Status `
    $internet.Status `
    "Internet"

Mostrar-Status `
    $dns.Status `
    "DNS"

Mostrar-Status `
    $jitter.Status `
    "Jitter"

Mostrar-Status `
    $rota.Status `
    "Rota"

Mostrar-Status `
    $https `
    "HTTPS"

Write-Host ""
Write-Host "DIAGNOSTICO FINAL : " -ForegroundColor Magenta -NoNewline

if ($diagnostico -eq "OK") {
    Write-Host $diagnostico -ForegroundColor Green
}
elseif ($diagnostico -eq "ATENCAO") {
    Write-Host $diagnostico -ForegroundColor Yellow
}
else {
    Write-Host $diagnostico -ForegroundColor Red
}

# ============================================================
# FINAL
# ============================================================

Write-Host ""

Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor DarkCyan
Write-Host "║ " -ForegroundColor DarkCyan -NoNewline
Write-Host "NETWORK DIAGNOSTIC SESSION TERMINATED" -ForegroundColor Cyan -NoNewline
Write-Host "       ║" -ForegroundColor DarkCyan
Write-Host "║ " -ForegroundColor DarkCyan -NoNewline
Write-Host "SOLUPT // DIAGNOSIS TOOLKIT" -ForegroundColor Magenta -NoNewline
Write-Host "                           ║" -ForegroundColor DarkCyan
Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor DarkCyan

Write-Host ""

Read-Host "Pressione ENTER para fechar"