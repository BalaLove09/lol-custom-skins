<#
.SYNOPSIS
    Instala as skins customizadas do grupo (lol-custom-skins) usando o CS LOL Manager.

.DESCRIPTION
    Sem parâmetros : instala/ativa todo o loadout (loadout.json).
    -Skin <nome>   : instala e ativa só uma skin da pasta skins/.
    -List          : lista as skins disponíveis e quais estão no loadout.
    -Update        : baixa a versão mais nova do repositório e deixa o PC igual ao loadout
                     (instala as novas e remove as que saíram).
    -NoLaunch      : não abre o CS LOL Manager no final.

.EXAMPLE
    .\install.ps1
    .\install.ps1 -Skin "Ahri - Neon Fox"
    .\install.ps1 -List
    .\install.ps1 -Update
#>
[CmdletBinding()]
param(
    [string]$Skin,
    [switch]$List,
    [switch]$Update,
    [switch]$NoLaunch
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# ---------------------------------------------------------------------------
# Configuração
# ---------------------------------------------------------------------------
$RepoOwner   = 'BalaLove09'
$RepoName    = 'lol-custom-skins'
$RepoBranch  = 'main'
$ManagerRepo = 'LeagueToolkit/cslol-manager'
$ManagerAsset = 'cslol-manager-windows.exe'

$BaseDir     = Join-Path $env:LOCALAPPDATA 'lol-custom-skins'
$ManagerDir  = Join-Path $BaseDir 'cslol-manager'
$ManagerExe  = Join-Path $ManagerDir 'cslol-manager.exe'
$InstalledDir = Join-Path $ManagerDir 'installed'
$ProfilesDir = Join-Path $ManagerDir 'profiles'
$StateFile   = Join-Path $BaseDir 'managed.json'   # skins instaladas por este script
$CacheDir    = Join-Path $BaseDir 'cache'          # arquivos baixados (info.json "download")
$BootstrapRepoDir = Join-Path $BaseDir 'repo'      # usado quando rodado via irm | iex

# ---------------------------------------------------------------------------
# Mensagens
# ---------------------------------------------------------------------------
function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "    [OK] $msg" -ForegroundColor Green }
function Write-Info($msg) { Write-Host "    $msg" }
function Write-Warn($msg) { Write-Host "    [AVISO] $msg" -ForegroundColor Yellow }
function Write-Fail($msg) { Write-Host "`n[ERRO] $msg" -ForegroundColor Red }

# ---------------------------------------------------------------------------
# Repositório (clone local ou cópia baixada)
# ---------------------------------------------------------------------------
function Test-RepoRoot($path) {
    return $path -and (Test-Path (Join-Path $path 'loadout.json')) -and (Test-Path (Join-Path $path 'skins'))
}

function Get-RepoZip($dest) {
    $zipUrl = "https://github.com/$RepoOwner/$RepoName/archive/refs/heads/$RepoBranch.zip"
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ("lcs-" + [guid]::NewGuid())
    New-Item -ItemType Directory -Force $tmp | Out-Null
    try {
        Write-Info "Baixando $zipUrl"
        Invoke-WebRequest $zipUrl -OutFile (Join-Path $tmp 'repo.zip') -UseBasicParsing
        Expand-Archive (Join-Path $tmp 'repo.zip') -DestinationPath (Join-Path $tmp 'x') -Force
        $inner = Get-ChildItem (Join-Path $tmp 'x') -Directory | Select-Object -First 1
        if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
        Move-Item $inner.FullName $dest
    } finally {
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Get-RepoRoot {
    # 1) Rodando de dentro de um clone
    if ($PSScriptRoot -and (Test-RepoRoot $PSScriptRoot)) { return $PSScriptRoot }

    # 2) Rodando via irm | iex: usa/baixa uma cópia em %LOCALAPPDATA%\lol-custom-skins\repo
    if (Test-RepoRoot $BootstrapRepoDir) { return $BootstrapRepoDir }

    Write-Step 'Baixando o repositório de skins do grupo'
    New-Item -ItemType Directory -Force $BaseDir | Out-Null
    if (Get-Command git -ErrorAction SilentlyContinue) {
        if (Test-Path $BootstrapRepoDir) { Remove-Item $BootstrapRepoDir -Recurse -Force }
        git clone --depth 1 -b $RepoBranch "https://github.com/$RepoOwner/$RepoName.git" $BootstrapRepoDir
        if ($LASTEXITCODE -ne 0) { throw 'Falha no git clone.' }
    } else {
        Get-RepoZip $BootstrapRepoDir
    }
    Write-Ok "Repositório em $BootstrapRepoDir"
    return $BootstrapRepoDir
}

function Update-Repo($root) {
    Write-Step 'Atualizando o repositório (git pull)'
    if (Test-Path (Join-Path $root '.git')) {
        if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw 'Git não encontrado. Instale em https://git-scm.com/download/win' }
        git -C $root pull --ff-only
        if ($LASTEXITCODE -ne 0) { throw 'git pull falhou. Verifique se você tem alterações locais não commitadas.' }
    } else {
        Get-RepoZip $root
    }
    Write-Ok 'Repositório atualizado.'
}

# ---------------------------------------------------------------------------
# Skins e loadout
# ---------------------------------------------------------------------------
function Get-Skins($root) {
    $skinsDir = Join-Path $root 'skins'
    $result = @()
    foreach ($dir in Get-ChildItem $skinsDir -Directory | Where-Object { $_.Name -notlike '_*' }) {
        $file = Get-ChildItem $dir.FullName -File | Where-Object { $_.Extension -in '.fantome', '.zip' } | Select-Object -First 1
        $infoPath = Join-Path $dir.FullName 'info.json'
        $info = if (Test-Path $infoPath) { Get-Content $infoPath -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }
        $download = if ($info) { $info.download } else { $null }
        # Arquivo grande no Git LFS sem o LFS instalado: vem só um "ponteiro" de texto.
        # Nesse caso baixa o arquivo real do GitHub (media.githubusercontent.com) para o cache.
        if ($file -and $file.Length -lt 1024 -and (Get-Content $file.FullName -TotalCount 1) -like 'version https://git-lfs*') {
            $rel = "skins/$($dir.Name)/$($file.Name)"
            $download = "https://media.githubusercontent.com/media/$RepoOwner/$RepoName/$RepoBranch/" + (($rel -split '/' | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/')
            $file = $null
        }
        $cached = $null
        $cacheDir = Join-Path $CacheDir $dir.Name
        if (-not $file -and (Test-Path $cacheDir)) {
            $cached = Get-ChildItem $cacheDir -File | Where-Object { $_.Extension -in '.fantome', '.zip' } | Select-Object -First 1
        }
        $result += [pscustomobject]@{
            Pasta    = $dir.Name
            Nome     = if ($info -and $info.nome) { $info.nome } else { $dir.Name }
            Campeao  = if ($info -and $info.campeao) { $info.campeao } else { ($dir.Name -split ' - ')[0] }
            Tipo     = if ($info -and $info.tipo) { $info.tipo } else { 'campeao' }
            Autor    = if ($info) { $info.autor } else { '' }
            Origem   = if ($info) { $info.link } else { '' }
            Download = $download
            Arquivo  = if ($file) { $file.FullName } elseif ($cached) { $cached.FullName } else { $null }
        }
    }
    return $result
}

# Garante o arquivo da skin: local em skins/<pasta>/, no cache, ou baixando de info.json "download".
function Get-SkinFile($s) {
    if ($s.Arquivo) { return $s.Arquivo }
    if (-not $s.Download) { return $null }
    $dir = Join-Path $CacheDir $s.Pasta
    New-Item -ItemType Directory -Force $dir | Out-Null
    $name = [uri]::UnescapeDataString([IO.Path]::GetFileName(([uri]$s.Download).AbsolutePath))
    if ($name -notmatch '\.(fantome|zip)$') { $name = "$($s.Pasta).fantome" }
    $dest = Join-Path $dir $name
    try {
        Write-Info "Baixando $($s.Nome)..."
        Invoke-WebRequest $s.Download -OutFile "$dest.part" -UseBasicParsing
        Move-Item "$dest.part" $dest -Force
        $s.Arquivo = $dest
        return $dest
    } catch {
        Remove-Item "$dest.part" -Force -ErrorAction SilentlyContinue
        Write-Warn "Não consegui baixar '$($s.Pasta)': $($_.Exception.Message)"
        return $null
    }
}

$script:Missing = @()
function Add-Missing($s) { $script:Missing += $s }

function Show-Missing($root) {
    if (-not $script:Missing) { return }
    Write-Step "Skins sem arquivo ($(@($script:Missing).Count)) - baixe na mão"
    Write-Info 'O site não permite download automático. Para cada uma: abra o link, clique em Download e'
    Write-Info "coloque o .fantome/.zip em $root\skins\<pasta>\ (ou em $CacheDir\<pasta>\)."
    foreach ($s in $script:Missing) { Write-Host ("    - {0,-40} {1}" -f $s.Pasta, $s.Origem) -ForegroundColor Yellow }
}

function Get-Loadout($root) {
    $path = Join-Path $root 'loadout.json'
    $data = Get-Content $path -Raw -Encoding UTF8 | ConvertFrom-Json
    return @($data.skins)
}

function Find-Skin($skins, $name) {
    $exact = $skins | Where-Object { $_.Pasta -eq $name -or $_.Nome -eq $name }
    if ($exact) { return @($exact)[0] }
    $partial = @($skins | Where-Object { $_.Pasta -like "*$name*" -or $_.Nome -like "*$name*" })
    if ($partial.Count -eq 1) { return $partial[0] }
    if ($partial.Count -gt 1) {
        Write-Warn "Mais de uma skin bate com '$name': $(($partial.Pasta) -join ', '). Seja mais específico."
    }
    return $null
}

# Resolve o loadout em skins reais, avisando sobre faltas e campeões repetidos.
function Resolve-Loadout($root, $skins) {
    $entries = Get-Loadout $root
    $resolved = @()
    $byChamp = @{}
    foreach ($e in $entries) {
        $s = Find-Skin $skins $e.pasta
        if (-not $s) { Write-Warn "Skin do loadout não encontrada em skins/: '$($e.pasta)' (escolhida por $($e.escolhidoPor))"; continue }
        if (-not (Get-SkinFile $s)) { Add-Missing $s; continue }
        # Mods que não são de campeão (som, mapa, pets...) não conflitam por campeão.
        if ($s.Tipo -ne 'campeao') { $resolved += $s; continue }
        $champ = if ($e.campeao) { $e.campeao } else { $s.Campeao }
        $key = $champ.ToLowerInvariant()
        if ($byChamp.ContainsKey($key)) {
            Write-Warn ("Duas skins para o mesmo campeão ($champ): '$($byChamp[$key].Pasta)' e '$($s.Pasta)'. " +
                        "O jogo só aceita um mod por campeão; ficando só com a primeira. Ajustem o loadout.json.")
            continue
        }
        $byChamp[$key] = $s
        $resolved += $s
    }
    return $resolved
}

# ---------------------------------------------------------------------------
# CS LOL Manager
# ---------------------------------------------------------------------------
function Stop-Manager {
    $p = Get-Process -Name 'cslol-manager' -ErrorAction SilentlyContinue
    if ($p) {
        Write-Info 'Fechando o CS LOL Manager aberto para atualizar as skins...'
        $p | Stop-Process -Force
        Start-Sleep -Seconds 1
    }
}

function Install-Manager {
    Write-Step 'Verificando o CS LOL Manager'
    $release = Invoke-RestMethod "https://api.github.com/repos/$ManagerRepo/releases/latest" -Headers @{ 'User-Agent' = 'lol-custom-skins' }
    $asset = $release.assets | Where-Object { $_.name -eq $ManagerAsset } | Select-Object -First 1
    if (-not $asset) { throw "Não achei o arquivo $ManagerAsset na última release do CS LOL Manager." }

    $versionFile = Join-Path $BaseDir 'cslol-version.txt'
    $current = if (Test-Path $versionFile) { (Get-Content $versionFile -Raw).Trim() } else { '' }
    if ((Test-Path $ManagerExe) -and $current -eq $release.tag_name) {
        Write-Ok "CS LOL Manager já está na versão mais recente ($current)."
        return
    }

    Write-Info "Baixando CS LOL Manager $($release.tag_name)..."
    Stop-Manager
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ("lcs-" + [guid]::NewGuid())
    New-Item -ItemType Directory -Force (Join-Path $tmp 'x') | Out-Null
    try {
        $sfx = Join-Path $tmp $ManagerAsset
        Invoke-WebRequest $asset.browser_download_url -OutFile $sfx -UseBasicParsing
        # O .exe da release é um 7-Zip autoextraível: -o<pasta> -y extrai sem perguntar.
        $p = Start-Process -FilePath $sfx -ArgumentList "-o`"$(Join-Path $tmp 'x')`"", '-y' -Wait -PassThru
        if ($p.ExitCode -ne 0) { throw "A extração do CS LOL Manager falhou (código $($p.ExitCode))." }
        $exe = Get-ChildItem (Join-Path $tmp 'x') -Recurse -Filter 'cslol-manager.exe' | Select-Object -First 1
        if (-not $exe) { throw 'cslol-manager.exe não encontrado no pacote baixado.' }

        New-Item -ItemType Directory -Force $ManagerDir | Out-Null
        # Copia por cima, preservando installed/, profiles/ e config.ini já existentes.
        Copy-Item (Join-Path $exe.DirectoryName '*') $ManagerDir -Recurse -Force
        Set-Content $versionFile $release.tag_name
        Write-Ok "CS LOL Manager instalado em $ManagerDir"
    } finally {
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# ---------------------------------------------------------------------------
# Pasta do League of Legends
# ---------------------------------------------------------------------------
function Test-GameDir($path) {
    return $path -and (Test-Path (Join-Path $path 'League of Legends.exe'))
}

function Resolve-GameDir($path) {
    if (-not $path) { return $null }
    $path = $path.Trim().Trim('"')
    foreach ($c in @($path, (Join-Path $path 'Game'))) { if (Test-GameDir $c) { return (Resolve-Path $c).Path } }
    return $null
}

function Get-ConfiguredLeaguePath {
    $cfg = Join-Path $ManagerDir 'config.ini'
    if (-not (Test-Path $cfg)) { return $null }
    $line = Get-Content $cfg | Where-Object { $_ -match '^leaguePath=' } | Select-Object -First 1
    if ($line) { return ($line -replace '^leaguePath=', '') -replace '/', '\' }
    return $null
}

function Find-LeagueDir {
    Write-Step 'Procurando a pasta do League of Legends'
    $candidates = @()

    # Já configurado no CS LOL Manager
    $candidates += Get-ConfiguredLeaguePath

    # Registro do Windows (desinstalador da Riot)
    $regKeys = @(
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Riot Game league_of_legends.live',
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Riot Game league_of_legends.live',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Riot Game league_of_legends.live'
    )
    foreach ($k in $regKeys) {
        try { $candidates += (Get-ItemProperty $k -ErrorAction Stop).InstallLocation } catch {}
    }

    # Metadados do Riot Client
    $yaml = Join-Path $env:ProgramData 'Riot Games\Metadata\league_of_legends.live\league_of_legends.live.product_settings.yaml'
    if (Test-Path $yaml) {
        $m = Select-String -Path $yaml -Pattern 'product_install_full_path:\s*"?([^"]+)"?' | Select-Object -First 1
        if ($m) { $candidates += $m.Matches[0].Groups[1].Value }
    }

    # Caminhos padrão em todos os discos
    foreach ($d in (Get-PSDrive -PSProvider FileSystem | Select-Object -ExpandProperty Root)) {
        $candidates += Join-Path $d 'Riot Games\League of Legends'
    }

    foreach ($c in $candidates) {
        $g = Resolve-GameDir $c
        if ($g) { Write-Ok "Encontrado: $g"; return $g }
    }

    Write-Warn 'Não encontrei o League of Legends automaticamente.'
    while ($true) {
        $answer = Read-Host '    Cole o caminho da pasta do League of Legends (ex.: D:\Riot Games\League of Legends)'
        $g = Resolve-GameDir $answer
        if ($g) { Write-Ok "Usando: $g"; return $g }
        Write-Warn "Não achei 'League of Legends.exe' em '$answer' nem em '$answer\Game'. Tente de novo."
    }
}

function Set-LeaguePath($gameDir) {
    $cfg = Join-Path $ManagerDir 'config.ini'
    $value = 'leaguePath=' + ($gameDir -replace '\\', '/')
    if (Test-Path $cfg) {
        $lines = @(Get-Content $cfg)
        if ($lines -match '^leaguePath=') {
            $lines = $lines | ForEach-Object { if ($_ -match '^leaguePath=') { $value } else { $_ } }
        } else {
            $idx = [array]::IndexOf($lines, '[General]')
            if ($idx -ge 0) { $lines = $lines[0..$idx] + $value + $(if ($idx + 1 -lt $lines.Count) { $lines[($idx + 1)..($lines.Count - 1)] }) }
            else { $lines = @('[General]', $value) + $lines }
        }
        Set-Content $cfg $lines
    } else {
        Set-Content $cfg @('[General]', $value)
    }
}

# ---------------------------------------------------------------------------
# Instalação de mods
# ---------------------------------------------------------------------------
function Get-ManagedState {
    if (Test-Path $StateFile) { return @((Get-Content $StateFile -Raw | ConvertFrom-Json).mods) }
    return @()
}

function Save-ManagedState($mods) {
    New-Item -ItemType Directory -Force $BaseDir | Out-Null
    @{ mods = @($mods | Sort-Object -Unique) } | ConvertTo-Json | Set-Content $StateFile -Encoding UTF8
}

function Install-Mod($skin) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $dest = Join-Path $InstalledDir $skin.Pasta
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ("lcs-" + [guid]::NewGuid())
    try {
        # .fantome é um .zip com META/info.json e WAD/
        [IO.Compression.ZipFile]::ExtractToDirectory($skin.Arquivo, $tmp)
        $root = $tmp
        if (-not (Test-Path (Join-Path $root 'META\info.json'))) {
            $meta = Get-ChildItem $tmp -Recurse -Filter 'info.json' | Where-Object { $_.Directory.Name -eq 'META' } | Select-Object -First 1
            if (-not $meta) { throw "O arquivo de '$($skin.Pasta)' não parece um mod válido (falta META/info.json)." }
            $root = $meta.Directory.Parent.FullName
        }
        if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
        New-Item -ItemType Directory -Force $InstalledDir | Out-Null
        Move-Item $root $dest
        Write-Ok "$($skin.Nome) ($($skin.Campeao))"
    } finally {
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Remove-Mod($name) {
    $dest = Join-Path $InstalledDir $name
    if (Test-Path $dest) { Remove-Item $dest -Recurse -Force; Write-Info "Removida: $name" }
}

function Get-CurrentProfileName {
    $f = Join-Path $ManagerDir 'current.profile'
    if (Test-Path $f) { $n = (Get-Content $f -Raw).Trim(); if ($n) { return $n } }
    return 'Default Profile'
}

function Get-ProfileMods($profileName) {
    $f = Join-Path $ProfilesDir "$profileName.profile"
    if (Test-Path $f) { return @(Get-Content $f | Where-Object { $_.Trim() }) }
    return @()
}

function Set-ProfileMods($profileName, $mods) {
    New-Item -ItemType Directory -Force $ProfilesDir | Out-Null
    $f = Join-Path $ProfilesDir "$profileName.profile"
    $text = (@($mods | Sort-Object -Unique) -join "`n")
    if ($text) { $text += "`n" }
    [IO.File]::WriteAllText($f, $text, (New-Object Text.UTF8Encoding $false))
    [IO.File]::WriteAllText((Join-Path $ManagerDir 'current.profile'), $profileName, (New-Object Text.UTF8Encoding $false))
}

# Sincroniza o PC com a lista $wanted. Com -RemoveExtras, remove mods do grupo que saíram.
function Sync-Mods($wanted, [switch]$RemoveExtras, [switch]$Additive) {
    Stop-Manager
    $managed = Get-ManagedState
    $wantedNames = @($wanted | ForEach-Object { $_.Pasta })

    Write-Step 'Instalando skins'
    if (-not $wanted) { Write-Info 'Nenhuma skin para instalar.' }
    foreach ($s in $wanted) { Install-Mod $s }

    $removed = @()
    if ($RemoveExtras) {
        $old = @($managed | Where-Object { $_ -notin $wantedNames })
        if ($old) {
            Write-Step 'Removendo skins que saíram do loadout'
            foreach ($m in $old) { Remove-Mod $m; $removed += $m }
        }
    }

    # Estado: o que este script gerencia
    if ($Additive) { $newManaged = @($managed) + $wantedNames } else { $newManaged = @($managed | Where-Object { $_ -notin $removed }) + $wantedNames }
    Save-ManagedState $newManaged

    # Perfil ativo: mantém mods pessoais (não gerenciados) que já estavam ativos + ativa as do grupo
    $profileName = Get-CurrentProfileName
    $active = @(Get-ProfileMods $profileName)
    $personal = @($active | Where-Object { $_ -notin $managed -and $_ -notin $removed -and (Test-Path (Join-Path $InstalledDir $_)) })
    if ($Additive) {
        $groupActive = @($active | Where-Object { $_ -in $managed }) + $wantedNames
    } else {
        $groupActive = $wantedNames
    }
    $groupActive = @($groupActive | Select-Object -Unique)
    $ok = @(Test-ModConflicts (@($personal) + @($groupActive)))
    $groupActive = @($groupActive | Where-Object { $_ -in $ok })
    $personal = @($personal | Where-Object { $_ -in $ok })
    Set-ProfileMods $profileName (@($personal) + @($groupActive))
    Write-Ok "Perfil '$profileName' com $($groupActive.Count) skin(s) do grupo ativada(s)."
}

function Get-HashPath($hash) {
    $dict = Join-Path $ManagerDir 'cslol-tools\hashes.game.txt'
    if (-not (Test-Path $dict)) { return $null }
    $key = $hash.ToLower().PadLeft(16, '0') + ' '
    foreach ($line in [IO.File]::ReadLines($dict)) { if ($line.StartsWith($key)) { return $line.Substring(17) } }
    return $null
}

# Testa conflitos de ARQUIVO entre os mods com o próprio mod-tools do CS LOL Manager
# (mesma regra do botão Run: dois mods com o mesmo arquivo e conteúdo diferente).
# Quando dois brigam, avisa e desativa o que vem depois na lista (ordem do loadout.json).
function Test-ModConflicts($mods) {
    $tool = Join-Path $ManagerDir 'cslol-tools\mod-tools.exe'
    if (-not $mods -or -not (Test-Path $tool) -or -not $script:GameDir) { return $mods }
    Write-Step 'Testando conflitos de arquivo entre os mods'
    $ErrorActionPreference = 'Continue'   # stderr do mod-tools não deve virar exceção
    $active =[Collections.Generic.List[string]]::new()
    foreach ($m in $mods) { $active.Add($m) }
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ("lcs-overlay-" + [guid]::NewGuid())
    try {
        for ($round = 0; $round -lt 50 -and $active.Count -gt 0; $round++) {
            $out = "`n" | & $tool mkoverlay $InstalledDir $tmp "--game:$($script:GameDir -replace '\\', '/')" "--mods:$($active -join '/')" --noTFT 2>&1 | ForEach-Object { "$_" }
            if ($LASTEXITCODE -eq 0) { break }
            $hash = ($out | Select-String 'Conflicting file: 0x([0-9a-fA-F]+)' | Select-Object -Last 1).Matches.Groups[1].Value
            $a = ($out | Select-String '^\s*this->name = (.+)$' | Select-Object -Last 1).Matches.Groups[1].Value
            $b = ($out | Select-String '^\s*other\.name = (.+)$' | Select-Object -Last 1).Matches.Groups[1].Value
            if (-not $hash -or -not $a -or -not $b -or -not $active.Contains($a) -or -not $active.Contains($b)) {
                Write-Warn 'Não consegui testar os conflitos (mod-tools falhou). Ativando sem teste.'
                Write-Info (($out | Select-String 'error' | Select-Object -Last 1) -as [string])
                break
            }
            $loser = if ($active.IndexOf($a) -gt $active.IndexOf($b)) { $a } else { $b }
            $winner = if ($loser -eq $a) { $b } else { $a }
            $path = Get-HashPath $hash
            $desc = if ($path) { $path } else { "0x$hash (nome desconhecido)" }
            Write-Warn "'$winner' e '$loser' brigam pelo arquivo $desc. Desativando '$loser'."
            [void]$active.Remove($loser)
            Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
        }
        if ($active.Count -eq @($mods).Count) { Write-Ok 'Nenhum conflito de arquivo.' }
    } finally {
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
    return $active.ToArray()
}

function New-DesktopShortcut {
    try {
        $desk = [Environment]::GetFolderPath('Desktop')   # funciona também com Área de Trabalho no OneDrive
        $lnk = Join-Path $desk 'CustomSkin for LoL.lnk'
        $shell = New-Object -ComObject WScript.Shell
        $s = $shell.CreateShortcut($lnk)
        if ((Test-Path $lnk) -and $s.TargetPath -eq $ManagerExe) { return }
        $s.TargetPath = $ManagerExe
        $s.WorkingDirectory = $ManagerDir
        $s.IconLocation = "$ManagerExe,0"
        $s.Description = 'CS LOL Manager - skins do grupo (lol-custom-skins)'
        $s.Save()
        Write-Ok "Atalho 'CustomSkin for LoL' criado na Área de Trabalho."
    } catch {
        Write-Warn "Não consegui criar o atalho na Área de Trabalho: $($_.Exception.Message)"
    }
}

function Start-Manager {
    if ($NoLaunch) { return }
    Write-Step 'Abrindo o CS LOL Manager'
    Start-Process -FilePath $ManagerExe -WorkingDirectory $ManagerDir
    Write-Host ''
    Write-Host '  PRÓXIMO PASSO: no CS LOL Manager, confira se as skins estão marcadas e clique em "Run".' -ForegroundColor Green
    Write-Host '  Deixe o CS LOL Manager aberto (com "Status: Waiting for league match to start") e jogue normalmente.' -ForegroundColor Green
    Write-Host '  Lembre: só você vê as skins dos amigos se você também estiver com o mesmo loadout ativo.' -ForegroundColor DarkGray
}

# ---------------------------------------------------------------------------
# Principal
# ---------------------------------------------------------------------------
try {
    Write-Host ''
    Write-Host '  lol-custom-skins - skins customizadas do grupo' -ForegroundColor Magenta
    Write-Host '  (skins feitas pela comunidade; não são oficiais nem suportadas pela Riot)' -ForegroundColor DarkGray

    $repo = Get-RepoRoot

    if ($List) {
        $skins = Get-Skins $repo
        $loadout = Get-Loadout $repo
        $inLoadout = @($loadout | ForEach-Object { $_.pasta })
        Write-Step "Skins disponíveis ($(@($skins).Count))"
        if (-not $skins) { Write-Info 'Nenhuma skin na pasta skins/ ainda.' }
        foreach ($s in $skins | Sort-Object Campeao, Nome) {
            $e = $loadout | Where-Object { $_.pasta -eq $s.Pasta } | Select-Object -First 1
            $mark = if ($e) { "[LOADOUT - escolhida por $($e.escolhidoPor)]" } else { '' }
            $warn = if ($s.Arquivo) { '' } elseif ($s.Download) { '(baixa ao instalar)' } else { '(falta arquivo: baixar na mão)' }
            $champ = if ($s.Tipo -eq 'campeao') { $s.Campeao } else { "($($s.Tipo))" }
            Write-Host ("    {0,-14} {1,-45} {2} {3}" -f $champ, $s.Pasta, $mark, $warn)
        }
        $missing = @($inLoadout | Where-Object { $_ -notin @($skins.Pasta) })
        foreach ($m in $missing) { Write-Warn "No loadout mas sem pasta em skins/: $m" }
        return
    }

    if ($Update) { Update-Repo $repo }

    Install-Manager
    New-DesktopShortcut
    $game = Find-LeagueDir
    $script:GameDir = $game
    Set-LeaguePath $game

    $skins = Get-Skins $repo
    if ($Skin) {
        $s = Find-Skin $skins $Skin
        if (-not $s) { throw "Skin '$Skin' não encontrada. Use -List para ver as disponíveis." }
        if (-not (Get-SkinFile $s)) { Add-Missing $s; Show-Missing $repo; throw "A skin '$($s.Pasta)' ainda não tem arquivo." }
        if ($s.Tipo -eq 'campeao') {
            $conflict = @(Get-Loadout $repo | Where-Object { $_.campeao -eq $s.Campeao -and $_.pasta -ne $s.Pasta })
            if ($conflict) { Write-Warn "O loadout já tem '$($conflict[0].pasta)' para $($s.Campeao). O jogo só usa um mod por campeão." }
        }
        Sync-Mods @($s) -Additive
    } else {
        $wanted = Resolve-Loadout $repo $skins
        Sync-Mods $wanted -RemoveExtras
    }

    Show-Missing $repo
    Start-Manager
    Write-Host "`n  Pronto!`n" -ForegroundColor Green
} catch {
    Write-Fail $_.Exception.Message
    Write-Host '  Se precisar de ajuda, mande essa mensagem no grupo.' -ForegroundColor DarkGray
    if ($PSCommandPath) { exit 1 }
}
