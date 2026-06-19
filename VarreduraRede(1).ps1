<#
.SYNOPSIS
    Varredura de Rede - identifica o gateway do cliente automaticamente e
    escaneia todos os IPs da faixa de rede (ping sweep).
.DESCRIPTION
    Detecta gateway/mascara de sub-rede, calcula a faixa de IPs da rede,
    pinga todos os hosts em paralelo, resolve hostname e MAC dos que
    responderem, e gera um relatorio em HTML.
.NOTES
    Nao precisa ser executado como administrador.
    Para rodar (caso a politica de execucao bloqueie):
        powershell -ExecutionPolicy Bypass -File .\VarreduraRede.ps1
#>

# ============================================================
# CONFIGURACOES (ajuste aqui se precisar)
# ============================================================
$ErrorActionPreference = "SilentlyContinue"
$dataHora       = Get-Date -Format "yyyyMMdd_HHmmss"
$pastaDestino   = "$env:USERPROFILE\Desktop"
$arquivoHtml    = Join-Path $pastaDestino "Varredura_Rede_$dataHora.html"
$timeoutMs      = 300     # timeout do ping por host (ms)
$maxConcorrencia = 40     # quantos hosts pinga por vez (lote)
$limiteMaximoHosts = 1024 # se a faixa detectada for maior que isso, cai para /24 no gateway

# Opcional: force uma faixa manual no formato "192.168.1.0/24". Deixe em branco para autodetectar.
$faixaManual = ""

$cronometro = [System.Diagnostics.Stopwatch]::StartNew()

# ============================================================
# FUNCOES AUXILIARES (conversao de IP <-> inteiro)
# ============================================================
function IP-ParaInt64 {
    param([string]$IP)
    $bytes = ([System.Net.IPAddress]::Parse($IP)).GetAddressBytes()
    if ([BitConverter]::IsLittleEndian) { [Array]::Reverse($bytes) }
    return [int64]([BitConverter]::ToUInt32($bytes, 0))
}

function Int64-ParaIP {
    param([int64]$Valor)
    $bytes = [BitConverter]::GetBytes([uint32]$Valor)
    if ([BitConverter]::IsLittleEndian) { [Array]::Reverse($bytes) }
    return ([System.Net.IPAddress]::new($bytes)).ToString()
}

function Obter-MascaraInt64 {
    param([int]$PrefixLength)
    if ($PrefixLength -le 0) { return 0 }
    if ($PrefixLength -ge 32) { return 4294967295 }
    return [int64](4294967295 - ([math]::Pow(2, 32 - $PrefixLength) - 1))
}

Write-Host "==================== IDENTIFICANDO GATEWAY E REDE ====================" -ForegroundColor Cyan

# ============================================================
# 1. DETECTAR GATEWAY, IP LOCAL E MASCARA
# ============================================================
$gateway = $null
$ipLocal = $null
$prefixLength = 24

if ($faixaManual -ne "") {
    $partes = $faixaManual -split "/"
    $redeBase = $partes[0]
    $prefixLength = [int]$partes[1]
    $redeInt = (IP-ParaInt64 $redeBase) -band (Obter-MascaraInt64 $prefixLength)
    Write-Host "Usando faixa manual: $faixaManual" -ForegroundColor Yellow
} else {
    $rotaPadrao = Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue |
        Where-Object { $_.NextHop -ne "0.0.0.0" } |
        Sort-Object -Property RouteMetric |
        Select-Object -First 1

    if (-not $rotaPadrao) {
        Write-Host "ERRO: nao foi possivel detectar o gateway automaticamente. Defina `$faixaManual` no inicio do script." -ForegroundColor Red
        return
    }

    $gateway      = $rotaPadrao.NextHop
    $ifIndex      = $rotaPadrao.InterfaceIndex
    $adaptador    = Get-NetAdapter -InterfaceIndex $ifIndex -ErrorAction SilentlyContinue
    $ipConfig     = Get-NetIPAddress -InterfaceIndex $ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | Select-Object -First 1
    $ipLocal      = $ipConfig.IPAddress
    $prefixLength = $ipConfig.PrefixLength

    Write-Host "Gateway detectado: $gateway" -ForegroundColor Green
    Write-Host "Adaptador: $($adaptador.Name) ($($adaptador.InterfaceDescription))" -ForegroundColor Green
    Write-Host "IP local: $ipLocal / $prefixLength" -ForegroundColor Green

    $redeInt = (IP-ParaInt64 $ipLocal) -band (Obter-MascaraInt64 $prefixLength)
}

# ============================================================
# 2. CALCULAR FAIXA DE IPs A ESCANEAR
# ============================================================
$mascaraInt    = Obter-MascaraInt64 $prefixLength
$wildcardInt   = 4294967295 - $mascaraInt
$broadcastInt  = $redeInt -bor $wildcardInt
$primeiroHost  = $redeInt + 1
$ultimoHost    = $broadcastInt - 1
$totalHosts    = $ultimoHost - $primeiroHost + 1

if ($totalHosts -gt $limiteMaximoHosts -and $faixaManual -eq "") {
    Write-Host "AVISO: faixa detectada (/$prefixLength) tem $totalHosts hosts, maior que o limite configurado." -ForegroundColor Yellow
    Write-Host "Restringindo varredura ao /24 que contem o gateway." -ForegroundColor Yellow
    $prefixLength = 24
    $mascaraInt   = Obter-MascaraInt64 $prefixLength
    $wildcardInt  = 4294967295 - $mascaraInt
    $redeInt      = (IP-ParaInt64 $ipLocal) -band $mascaraInt
    $broadcastInt = $redeInt -bor $wildcardInt
    $primeiroHost = $redeInt + 1
    $ultimoHost   = $broadcastInt - 1
    $totalHosts   = $ultimoHost - $primeiroHost + 1
}

$redeBaseStr = Int64-ParaIP $redeInt
Write-Host "Faixa de rede: $redeBaseStr/$prefixLength  ($totalHosts hosts a testar)" -ForegroundColor Cyan
Write-Host ""

# ============================================================
# 3. VARREDURA (PING SWEEP EM LOTES PARALELOS)
# ============================================================
Write-Host "==================== ESCANEANDO REDE ====================" -ForegroundColor Cyan

# IMPORTANTE: nao usar o operador de intervalo "$primeiroHost..$ultimoHost" aqui.
# Com valores Int64 grandes (qualquer IP cujo 1o octeto seja >= 128 ja passa de 2 bilhoes),
# esse operador pode falhar silenciosamente em algumas versoes do Windows PowerShell e
# devolver uma lista vazia, sem erro nenhum - foi o que causou "Hosts testados: 0".
# Um for explicito com Int64 e 100% confiavel.
$listaIps = New-Object System.Collections.Generic.List[string]
for ($atualInt = $primeiroHost; $atualInt -le $ultimoHost; $atualInt++) {
    try {
        $listaIps.Add((Int64-ParaIP $atualInt))
    } catch {
        Write-Host "AVISO: falha ao converter o valor $atualInt para IP, pulando." -ForegroundColor Yellow
    }
}

if ($listaIps.Count -eq 0) {
    Write-Host "ERRO: a lista de IPs a escanear ficou vazia (primeiroHost=$primeiroHost, ultimoHost=$ultimoHost). Abortando." -ForegroundColor Red
    return
}

$ativos   = New-Object System.Collections.Generic.List[Object]
$contador = 0
$totalIps = $listaIps.Count

for ($i = 0; $i -lt $listaIps.Count; $i += $maxConcorrencia) {
    $fim  = [math]::Min($i + $maxConcorrencia - 1, $listaIps.Count - 1)
    $lote = $listaIps[$i..$fim]

    $tarefas = @{}
    $listaTarefas = New-Object System.Collections.Generic.List[System.Threading.Tasks.Task]
    foreach ($ip in $lote) {
        $ping  = New-Object System.Net.NetworkInformation.Ping
        $tarefa = $ping.SendPingAsync($ip, $timeoutMs)
        $tarefas[$ip] = $tarefa
        $listaTarefas.Add($tarefa)
    }
    [System.Threading.Tasks.Task]::WaitAll($listaTarefas.ToArray())

    foreach ($ip in $lote) {
        $contador++
        Write-Progress -Activity "Escaneando $redeBaseStr/$prefixLength" -Status "$ip  ($contador de $totalIps)" -PercentComplete (($contador / $totalIps) * 100)

        $resposta = $tarefas[$ip].Result
        if ($resposta.Status -eq "Success") {
            $ativos.Add([PSCustomObject]@{
                IP            = $ip
                IPInt         = (IP-ParaInt64 $ip)
                TempoResposta = $resposta.RoundtripTime
                Hostname      = ""
                MAC           = ""
                Observacao    = ""
            })
        }
    }
}
Write-Progress -Activity "Escaneando" -Completed

# ============================================================
# 4. ENRIQUECER HOSTS ATIVOS (HOSTNAME + MAC)
# ============================================================
Write-Host ""
Write-Host "==================== IDENTIFICANDO HOSTS ATIVOS ====================" -ForegroundColor Cyan

foreach ($ativo in $ativos) {
    try {
        $ativo.Hostname = ([System.Net.Dns]::GetHostEntry($ativo.IP)).HostName
    } catch {
        $ativo.Hostname = "(sem PTR/reverso)"
    }

    $vizinho = Get-NetNeighbor -IPAddress $ativo.IP -AddressFamily IPv4 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($vizinho) { $ativo.MAC = $vizinho.LinkLayerAddress }

    if ($gateway -and $ativo.IP -eq $gateway) { $ativo.Observacao = "Gateway" }
    elseif ($ipLocal -and $ativo.IP -eq $ipLocal) { $ativo.Observacao = "Este computador" }

    $cor = if ($ativo.Observacao -eq "Gateway") { "Magenta" } elseif ($ativo.Observacao -eq "Este computador") { "Cyan" } else { "Green" }
    Write-Host ("{0,-15} {1,6} ms   {2,-17}   {3,-30} {4}" -f $ativo.IP, $ativo.TempoResposta, $ativo.MAC, $ativo.Hostname, $ativo.Observacao) -ForegroundColor $cor
}

$cronometro.Stop()

# ============================================================
# 5. RESUMO FINAL
# ============================================================
Write-Host ""
Write-Host "==================== RESUMO ====================" -ForegroundColor Cyan
Write-Host "Faixa escaneada: $redeBaseStr/$prefixLength"
Write-Host "Hosts testados: $totalIps"
Write-Host "Hosts ativos: $($ativos.Count)"
Write-Host "Tempo total: $([math]::Round($cronometro.Elapsed.TotalSeconds,1)) segundos"

# ============================================================
# 6. GERACAO DO RELATORIO HTML
# ============================================================
$ativosOrdenados = $ativos | Sort-Object IPInt

$linhasHtml = $ativosOrdenados | ForEach-Object {
    $corObs = switch ($_.Observacao) {
        "Gateway"          { "background:#6a1b9a;color:white;" }
        "Este computador"  { "background:#0277bd;color:white;" }
        default            { "" }
    }
    "<tr><td>$($_.IP)</td><td>$($_.TempoResposta) ms</td><td>$($_.MAC)</td><td>$($_.Hostname)</td><td style='$corObs;font-weight:bold;text-align:center;'>$($_.Observacao)</td></tr>"
}

$html = @"
<html>
<head>
<meta charset='UTF-8'>
<title>Relatorio de Varredura de Rede</title>
<style>
body { font-family: Segoe UI, Arial, sans-serif; margin: 30px; background:#f4f4f4; }
h1 { color:#333; }
table { border-collapse: collapse; width: 100%; background:white; }
th, td { border: 1px solid #ddd; padding: 8px; font-size: 14px; }
th { background:#333; color:white; text-align:left; }
.resumo { margin-bottom: 20px; font-size: 16px; }
</style>
</head>
<body>
<h1>Relatorio de Varredura de Rede</h1>
<p><b>Faixa escaneada:</b> $redeBaseStr/$prefixLength &nbsp;|&nbsp; <b>Gateway:</b> $gateway &nbsp;|&nbsp; <b>Data:</b> $(Get-Date -Format "dd/MM/yyyy HH:mm:ss")</p>
<div class="resumo">
<b>Hosts testados:</b> $totalIps &nbsp; <b>Hosts ativos:</b> $($ativos.Count) &nbsp; <b>Tempo total:</b> $([math]::Round($cronometro.Elapsed.TotalSeconds,1))s
</div>
<table>
<tr><th>IP</th><th>Tempo resposta</th><th>MAC</th><th>Hostname</th><th>Observacao</th></tr>
$($linhasHtml -join "`n")
</table>
</body>
</html>
"@

$html | Out-File -FilePath $arquivoHtml -Encoding UTF8
Write-Host ""
Write-Host "Relatorio salvo em: $arquivoHtml" -ForegroundColor Cyan
Write-Host "Abrindo relatorio..." -ForegroundColor Cyan
Invoke-Item $arquivoHtml
