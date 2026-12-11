# ============================================================
# ISAAC // SUPPORT ACCOUNT PROVISIONING
# SUPPORT ACCOUNT SETUP
# PowerShell 5.1+
# ============================================================

Clear-Host

$ErrorActionPreference = "SilentlyContinue"

# ============================================================
# CONFIGURACAO
# ============================================================

$UsuarioSuporte = "nicolas"

$SenhaSuporte = ConvertTo-SecureString `
    "d3xt3r!m0rg4n" `
    -AsPlainText `
    -Force

# ============================================================
# FUNCOES - ADMINISTRADOR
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
        Write-Host "  [ " -ForegroundColor DarkCyan -NoNewline
        Write-Host "WARN" -ForegroundColor Yellow -NoNewline
        Write-Host " ] " -ForegroundColor DarkCyan -NoNewline
        Write-Host "Privilegios administrativos necessarios." -ForegroundColor Yellow

        Write-Host ""
        Write-Host "  Solicitando elevacao do Windows..." -ForegroundColor Cyan
        Write-Host ""

        Start-Process powershell.exe `
            -Verb RunAs `
            -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""

        exit
    }
}

# ============================================================
# FUNCAO - STATUS
# ============================================================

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
# FUNCAO - TITULO
# ============================================================

function Mostrar-Titulo {

    param(
        [string]$Titulo
    )

    Write-Host ""
    Write-Host "  ┌────────────────────────────────────────────────────────┐" -ForegroundColor DarkMagenta
    Write-Host "  │ " -ForegroundColor DarkMagenta -NoNewline
    Write-Host $Titulo -ForegroundColor Cyan -NoNewline
    Write-Host (" " * ([math]::Max(0, 56 - $Titulo.Length))) -NoNewline
    Write-Host "│" -ForegroundColor DarkMagenta
    Write-Host "  └────────────────────────────────────────────────────────┘" -ForegroundColor DarkMagenta
    Write-Host ""
}

# ============================================================
# INICIALIZACAO
# ============================================================

Solicitar-Administrador

Mostrar-Titulo "SUPPORT ACCOUNT PROVISIONING"

Write-Host "  ISAAC // SUPPORT ACCOUNT SETUP" -ForegroundColor Magenta
Write-Host ""

Write-Host "  Usuario : " -ForegroundColor DarkCyan -NoNewline
Write-Host $UsuarioSuporte -ForegroundColor Gray

Write-Host "  Tipo    : " -ForegroundColor DarkCyan -NoNewline
Write-Host "Administrador local" -ForegroundColor Yellow

Write-Host "  Senha   : " -ForegroundColor DarkCyan -NoNewline
Write-Host "Configurada automaticamente" -ForegroundColor Gray

Write-Host "  Expira  : " -ForegroundColor DarkCyan -NoNewline
Write-Host "NUNCA" -ForegroundColor Green

Write-Host ""

# ============================================================
# VERIFICAR USUARIO
# ============================================================

Mostrar-Titulo "VALIDANDO CONTA"

$usuarioExistente = Get-LocalUser `
    -Name $UsuarioSuporte `
    -ErrorAction SilentlyContinue

if ($usuarioExistente) {

    Mostrar-Status `
        "INFO" `
        "A conta '$UsuarioSuporte' ja existe."

    # --------------------------------------------------------
    # ATUALIZAR SENHA
    # --------------------------------------------------------

    try {

        Set-LocalUser `
            -Name $UsuarioSuporte `
            -Password $SenhaSuporte

        Mostrar-Status `
            "OK" `
            "Senha da conta atualizada."

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Nao foi possivel atualizar a senha."
    }

}
else {

    # --------------------------------------------------------
    # CRIAR USUARIO
    # --------------------------------------------------------

    try {

        New-LocalUser `
            -Name $UsuarioSuporte `
            -Password $SenhaSuporte `
            -Description "ISAAC // Support Account" `
            -PasswordNeverExpires:$true `
            -UserMayNotChangePassword:$false

        Mostrar-Status `
            "OK" `
            "Conta de suporte criada."

    }
    catch {

        Mostrar-Status `
            "CRITICO" `
            "Nao foi possivel criar a conta."

        Write-Host ""
        Write-Host "  Detalhes:" -ForegroundColor DarkCyan
        Write-Host "  $($_.Exception.Message)" -ForegroundColor Red

        Read-Host "Pressione ENTER para fechar"

        exit
    }
}

# ============================================================
# CONFIGURAR SENHA
# ============================================================

Mostrar-Titulo "CONFIGURANDO CREDENCIAIS"

try {

    Set-LocalUser `
        -Name $UsuarioSuporte `
        -Password $SenhaSuporte

    Mostrar-Status `
        "OK" `
        "Senha configurada."

}
catch {

    Mostrar-Status `
        "CRITICO" `
        "Falha ao configurar a senha."
}

# ============================================================
# SENHA NUNCA EXPIRA
# ============================================================

try {

    Set-LocalUser `
        -Name $UsuarioSuporte `
        -PasswordNeverExpires $true

    Mostrar-Status `
        "OK" `
        "Senha configurada para nunca expirar."

}
catch {

    Mostrar-Status `
        "CRITICO" `
        "Nao foi possivel configurar a expiracao da senha."
}

# ============================================================
# ATIVAR CONTA
# ============================================================

try {

    Enable-LocalUser `
        -Name $UsuarioSuporte

    Mostrar-Status `
        "OK" `
        "Conta habilitada."

}
catch {

    Mostrar-Status `
        "ATENCAO" `
        "Nao foi possivel confirmar a ativacao da conta."
}

# ============================================================
# GRUPO ADMINISTRADORES
# ============================================================

Mostrar-Titulo "PRIVILEGIOS DE SUPORTE"

try {

    $grupoAdministradores = Get-LocalGroup |
        Where-Object {
            $_.SID.Value -eq "S-1-5-32-544"
        }

    if ($grupoAdministradores) {

        $membro = Get-LocalGroupMember `
            -Group $grupoAdministradores.Name `
            -ErrorAction SilentlyContinue |
            Where-Object {
                $_.Name -match "\\$UsuarioSuporte$"
            }

        if (-not $membro) {

            Add-LocalGroupMember `
                -Group $grupoAdministradores.Name `
                -Member $UsuarioSuporte

            Mostrar-Status `
                "OK" `
                "Conta adicionada aos Administradores locais."

        }
        else {

            Mostrar-Status `
                "OK" `
                "Conta ja pertence aos Administradores locais."
        }
    }
}
catch {

    Mostrar-Status `
        "CRITICO" `
        "Nao foi possivel configurar os privilegios administrativos."
}

# ============================================================
# VALIDACAO FINAL
# ============================================================

Mostrar-Titulo "VALIDACAO FINAL"

$usuarioFinal = Get-LocalUser `
    -Name $UsuarioSuporte `
    -ErrorAction SilentlyContinue

if ($usuarioFinal) {

    Write-Host "  Usuario              : $($usuarioFinal.Name)" -ForegroundColor Gray
    Write-Host "  Ativo                : $($usuarioFinal.Enabled)" -ForegroundColor Gray
    Write-Host "  Senha nunca expira   : $($usuarioFinal.PasswordNeverExpires)" -ForegroundColor Gray

    $ehAdministrador = Get-LocalGroupMember `
        -Group $grupoAdministradores.Name `
        -ErrorAction SilentlyContinue |
        Where-Object {
            $_.Name -match "\\$UsuarioSuporte$"
        }

    if ($ehAdministrador) {

        Write-Host "  Administrador local  : SIM" -ForegroundColor Green

    }
    else {

        Write-Host "  Administrador local  : NAO" -ForegroundColor Yellow
    }

    Write-Host ""

    Mostrar-Status `
        "OK" `
        "Conta de suporte configurada com sucesso."

}
else {

    Mostrar-Status `
        "CRITICO" `
        "Falha na validacao da conta."
}

# ============================================================
# FINAL
# ============================================================

Write-Host ""
Write-Host "  ╔════════════════════════════════════════════════════════╗" -ForegroundColor DarkCyan
Write-Host "  ║ " -ForegroundColor DarkCyan -NoNewline
Write-Host "SUPPORT ACCOUNT READY" -ForegroundColor Cyan -NoNewline
Write-Host "                              ║" -ForegroundColor DarkCyan
Write-Host "  ║ " -ForegroundColor DarkCyan -NoNewline
Write-Host "ISAAC // SUPPORT SYSTEM" -ForegroundColor Magenta -NoNewline
Write-Host "                              ║" -ForegroundColor DarkCyan
Write-Host "  ╚════════════════════════════════════════════════════════╝" -ForegroundColor DarkCyan

Write-Host ""
Read-Host "Pressione ENTER para fechar"