# Instalador "sem clonar" do lol-custom-skins.
# Uso:  irm https://raw.githubusercontent.com/BalaLove09/lol-custom-skins/main/web-install.ps1 | iex
# Este arquivo fica so em ASCII (sem acentos) de proposito: funciona com "irm | iex" em qualquer Windows.
# Ele baixa/atualiza o repositorio em %LOCALAPPDATA%\lol-custom-skins\repo e roda o install.ps1 de la.
param(
    [string]$Skin,
    [switch]$List,
    [switch]$Update,
    [switch]$NoLaunch
)

& {
    $ErrorActionPreference = 'Stop'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $owner = 'BalaLove09'; $name = 'lol-custom-skins'; $branch = 'main'
    $base = Join-Path $env:LOCALAPPDATA 'lol-custom-skins'
    $repo = Join-Path $base 'repo'
    New-Item -ItemType Directory -Force $base | Out-Null

    try {
        if ((Test-Path (Join-Path $repo '.git')) -and (Get-Command git -ErrorAction SilentlyContinue)) {
            Write-Host '==> Atualizando o pacote de skins (git pull)...' -ForegroundColor Cyan
            git -C $repo pull --ff-only
        } elseif (Get-Command git -ErrorAction SilentlyContinue) {
            Write-Host '==> Baixando o pacote de skins (git clone)...' -ForegroundColor Cyan
            if (Test-Path $repo) { Remove-Item $repo -Recurse -Force }
            git clone --depth 1 -b $branch "https://github.com/$owner/$name.git" $repo
        } else {
            Write-Host '==> Baixando o pacote de skins (zip)...' -ForegroundColor Cyan
            $tmp = Join-Path ([IO.Path]::GetTempPath()) ('lcs-' + [guid]::NewGuid())
            New-Item -ItemType Directory -Force $tmp | Out-Null
            Invoke-WebRequest "https://github.com/$owner/$name/archive/refs/heads/$branch.zip" -OutFile "$tmp\repo.zip" -UseBasicParsing
            Expand-Archive "$tmp\repo.zip" -DestinationPath "$tmp\x" -Force
            if (Test-Path $repo) { Remove-Item $repo -Recurse -Force }
            Move-Item (Get-ChildItem "$tmp\x" -Directory | Select-Object -First 1).FullName $repo
            Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
        }
    } catch {
        Write-Host "[ERRO] Nao foi possivel baixar o pacote: $($_.Exception.Message)" -ForegroundColor Red
        return
    }

    $script = Join-Path $repo 'install.ps1'
    if (-not (Test-Path $script)) { Write-Host '[ERRO] install.ps1 nao encontrado no pacote.' -ForegroundColor Red; return }
    $opts = @{}
    if ($Skin) { $opts.Skin = $Skin }
    if ($List) { $opts.List = $true }
    if ($NoLaunch) { $opts.NoLaunch = $true }
    # O repositorio acabou de ser atualizado; -Update aqui so repetiria o download.
    powershell -NoProfile -ExecutionPolicy Bypass -File $script @(
        if ($opts.Skin) { '-Skin'; $opts.Skin }
        if ($opts.List) { '-List' }
        if ($opts.NoLaunch) { '-NoLaunch' }
    )
}
