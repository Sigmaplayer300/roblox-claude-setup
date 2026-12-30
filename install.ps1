# Roblox + Claude Code setup for Windows. Safe to run more than once.
# This file is ASCII only on purpose (Windows PowerShell 5.1 encoding).

function Install-RobloxClaudeSetup {
    # ---- CHANGE THIS to your own GitHub "name/repo" before publishing ----
    $SetupRepo = 'Sigmaplayer300/roblox-claude-setup'
    # ----------------------------------------------------------------------
    $VaultTag = 'v2.5.0'
    $VaultUrl = "https://github.com/lihfolk-cy/v2-vault/archive/refs/tags/$VaultTag.zip"

    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    $root = Join-Path $env:USERPROFILE 'LihFolk'
    if ($env:LIHFOLK_DIR) { $root = $env:LIHFOLK_DIR }
    $configDir = Join-Path $env:USERPROFILE '.claude'
    if ($env:CLAUDE_CONFIG_DIR) { $configDir = $env:CLAUDE_CONFIG_DIR }
    $package = Join-Path $root 'v2-vault'
    $vault = Join-Path $package 'LihFolk Vault V2'
    $bundle = Join-Path $root 'setup'
    $problems = New-Object System.Collections.ArrayList

    function Write-Step($text) { Write-Host "`n== $text" -ForegroundColor Cyan }

    function Update-SessionPath {
        $env:Path = @(
            [Environment]::GetEnvironmentVariable('Path', 'Machine'),
            [Environment]::GetEnvironmentVariable('Path', 'User'),
            (Join-Path $env:USERPROFILE '.local\bin'),
            $env:Path
        ) -join ';'
    }

    function Install-Tool($command, $wingetId) {
        if (Get-Command $command -ErrorAction SilentlyContinue) { Write-Host "$command ist schon da."; return }
        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            [void]$problems.Add("$wingetId fehlt und winget ist nicht vorhanden: bitte selbst installieren."); return
        }
        & winget install --id $wingetId -e --source winget --accept-package-agreements --accept-source-agreements | Out-Host
        Update-SessionPath
        if (-not (Get-Command $command -ErrorAction SilentlyContinue)) { [void]$problems.Add("$wingetId wurde nicht gefunden. PC neu starten und den Befehl nochmal starten.") }
    }

    # Downloads a GitHub zip and moves its single top folder to $destination.
    function Get-RepoZip($url, $destination) {
        $temp = Join-Path $root ('tmp-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
        New-Item -ItemType Directory -Path $temp | Out-Null
        try {
            $zip = Join-Path $temp 'r.zip'
            Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
            $out = Join-Path $temp 'x'
            New-Item -ItemType Directory -Path $out | Out-Null
            & "$env:SystemRoot\System32\tar.exe" -xf $zip -C $out
            if ($LASTEXITCODE -ne 0) { throw "Entpacken fehlgeschlagen: $url" }
            Move-Item -LiteralPath (Get-ChildItem $out -Directory | Select-Object -First 1).FullName -Destination $destination
        } finally {
            Remove-Item -LiteralPath $temp -Recurse -Force -Confirm:$false
        }
    }

    function Invoke-Claude([string[]]$arguments, [string]$label) {
        $ErrorActionPreference = 'Continue'
        & claude @arguments | Out-Host
        if ($LASTEXITCODE -ne 0) { [void]$problems.Add("$label hat nicht geklappt (siehe Meldung oben).") }
    }

    function Add-Mcp($name, [string[]]$options) {
        $ErrorActionPreference = 'Continue'
        & claude mcp get $name 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) { Write-Host "$name ist schon eingerichtet, bleibt wie es ist."; return }
        Invoke-Claude (@('mcp', 'add', '--scope', 'user') + $options) "MCP-Server $name"
    }

    Write-Step 'Programme'
    Update-SessionPath
    Install-Tool 'node' 'OpenJS.NodeJS.LTS'
    $obsidianExe = @("$env:LOCALAPPDATA\Programs\Obsidian\Obsidian.exe", "$env:LOCALAPPDATA\Obsidian\Obsidian.exe", "$env:ProgramFiles\Obsidian\Obsidian.exe")
    if ($obsidianExe | Where-Object { Test-Path $_ }) { Write-Host 'Obsidian ist schon da.' }
    elseif (Get-Command winget -ErrorAction SilentlyContinue) {
        & winget install --id Obsidian.Obsidian -e --source winget --accept-package-agreements --accept-source-agreements | Out-Host
        if ($LASTEXITCODE -ne 0) { [void]$problems.Add('Obsidian bitte selbst installieren: https://obsidian.md/download') }
    } else { [void]$problems.Add('Obsidian bitte selbst installieren: https://obsidian.md/download') }
    if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
        Write-Host 'Claude Code wird mit dem offiziellen Installer installiert ...'
        Invoke-RestMethod https://claude.ai/install.ps1 | Invoke-Expression
        Update-SessionPath
    }
    if (-not (Get-Command claude -ErrorAction SilentlyContinue)) { throw 'Claude Code wurde nicht gefunden. Neues PowerShell-Fenster aufmachen und nochmal starten.' }

    Write-Step 'LihFolk Vault (vom offiziellen GitHub, ca. 41 MB)'
    New-Item -ItemType Directory -Force -Path $root | Out-Null
    if (Test-Path -LiteralPath $vault) { Write-Host "Schon vorhanden, bleibt unangetastet: $vault" }
    else { Get-RepoZip $VaultUrl $package }

    Write-Step 'Plugins'
    if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot 'plugins\yt-script'))) {
        # Started from a downloaded folder: use the files next to this script.
        New-Item -ItemType Directory -Force -Path $bundle | Out-Null
        Copy-Item (Join-Path $PSScriptRoot 'plugins') -Destination $bundle -Recurse -Force
    } elseif (-not (Test-Path (Join-Path $bundle 'plugins'))) {
        Get-RepoZip "https://github.com/$SetupRepo/archive/refs/heads/main.zip" $bundle
    }
    # GitHub's browser upload can drop folders that start with a dot, so the manifests are written here.
    $setupPlugins = @(
        @{ name = 'check-ui-clean-roblox'; description = 'Check-UI cartoon/simulator design system for Roblox Studio UI' },
        @{ name = 'yt-script'; description = 'Write a YouTube video script from a raw idea' }
    )
    $manifests = @{}
    $manifests[$bundle + '\.claude-plugin\marketplace.json'] = @{
        name = 'roblox-claude-setup'; owner = @{ name = 'roblox-claude-setup' }
        plugins = @($setupPlugins | ForEach-Object { @{ name = $_.name; source = "./plugins/$($_.name)"; description = $_.description } })
    }
    foreach ($entry in $setupPlugins) { $manifests["$bundle\plugins\$($entry.name)\.claude-plugin\plugin.json"] = $entry }
    foreach ($file in $manifests.Keys) {
        if (Test-Path -LiteralPath $file) { continue }
        New-Item -ItemType Directory -Force -Path (Split-Path $file) | Out-Null
        [IO.File]::WriteAllText($file, ($manifests[$file] | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
    }
    Invoke-Claude @('plugin', 'marketplace', 'add', $package) 'Marketplace lihfolk'
    Invoke-Claude @('plugin', 'marketplace', 'add', $bundle) 'Marketplace roblox-claude-setup'
    foreach ($plugin in 'lihfolk@lihfolk', 'check-ui-clean-roblox@roblox-claude-setup', 'yt-script@roblox-claude-setup') {
        Invoke-Claude @('plugin', 'install', $plugin) "Plugin $plugin"
    }

    Write-Step 'MCP-Server'
    Add-Mcp 'obsidian-lihfolk' @('obsidian-lihfolk', '--', 'cmd', '/c', 'npx', '-y', '@bitbonsai/mcpvault@0.16.0', $vault)
    Add-Mcp 'figma' @('--transport', 'http', 'figma', 'https://mcp.figma.com/mcp')
    Add-Mcp 'meshy' @('--transport', 'http', 'meshy', 'https://mcp.meshy.ai/mcp')
    Add-Mcp 'sfxmint' @('--transport', 'http', 'sfxmint', 'https://sfxmint.com/mcp/oauth')
    $robloxBat = Join-Path $env:LOCALAPPDATA 'Roblox\mcp.bat'
    if (Test-Path $robloxBat) { Add-Mcp 'Roblox_Studio' @('Roblox_Studio', '--', 'cmd.exe', '/c', $robloxBat) }
    else { Write-Host 'Roblox-Studio-MCP nicht gefunden, wird ausgelassen. Studio installieren, MCP dort einschalten, dann nochmal starten.' }
    if (Test-Path "$env:ProgramFiles\Blender Foundation") {
        Install-Tool 'uvx' 'astral-sh.uv'
        $uvx = Get-Command uvx -ErrorAction SilentlyContinue
        if ($uvx) { Add-Mcp 'blender' @('blender', '-e', 'UV_NATIVE_TLS=true', '--', $uvx.Source, '--python', '3.12', 'blender-mcp==2.0.0') }
    } else { Write-Host 'Blender nicht gefunden, Blender-MCP wird ausgelassen.' }

    Write-Step 'CLAUDE.md'
    New-Item -ItemType Directory -Force -Path $configDir | Out-Null
    $claudeMd = Join-Path $configDir 'CLAUDE.md'
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $old = ''
    if (Test-Path -LiteralPath $claudeMd) { $old = [IO.File]::ReadAllText($claudeMd, $utf8) }
    if ($old -match 'LihFolk vault V2') { Write-Host 'Vault-Anleitung steht schon drin.' }
    else {
        $block = @'
# LihFolk vault V2 (Roblox knowledge base)

Vault: `{VAULT}`
Package root (AGENTS.md, skills, rubrics): `{PACKAGE}`
MCP server: `obsidian-lihfolk` (if its tools are missing, read the files directly).

For every task or question that touches Roblox (Luau, Studio, UI, game design, 3D assets, monetization, publishing),
use this vault without being asked, before planning or writing code:

1. Grep `INDEX_SLIM.md` in the vault (`title | path | tags`) for topic, service or API names, and `SYMPTOMS.md` for bugs.
2. For the best two or three notes, read the TL;DR first: grep `tldr:start` in the note with 10 lines after it.
3. Then open only the sections you need (grep `^## ` for headings). Do not read large notes whole.
4. For player data, purchases, paid random items, remotes, security or anything shipping to live players, always read
   the note's full `## Common mistakes` and `## Checklist` sections, plus the section with the exact numbers or API rules.
5. Name the notes used in one line of the reply. If nothing fits, say so and carry on.

- If the vault disagrees with current official Roblox docs, trust the docs and mention it.
- A project's own notes, code and conventions win over the vault's general advice.
- Skip the vault for tasks that have nothing to do with Roblox.
'@
        $block = $block.Replace('{VAULT}', $vault).Replace('{PACKAGE}', $package)
        if ($old) {
            Copy-Item -LiteralPath $claudeMd -Destination ("$claudeMd.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
            $block = $old.TrimEnd() + "`r`n`r`n" + $block
        }
        [IO.File]::WriteAllText($claudeMd, $block + "`r`n", $utf8)
        Write-Host "Geschrieben: $claudeMd"
    }

    if ($problems.Count) {
        Write-Host "`nFertig, aber das hier hat nicht geklappt:" -ForegroundColor Yellow
        $problems | ForEach-Object { Write-Host " - $_" -ForegroundColor Yellow }
    } else { Write-Host "`nAlles fertig!" -ForegroundColor Green }
    Write-Host @"

Noch zu tun:
 1. Claude Code neu starten.
 2. In Claude Code /mcp eingeben und bei figma, meshy und sfxmint mit dem eigenen Account anmelden.
 3. Obsidian: 'Open folder as vault' und diesen Ordner nehmen:
    $vault
"@
}

Install-RobloxClaudeSetup
