# Roblox-Setup für Claude Code

Richtet Claude Code unter Windows mit Roblox-Plugins, MCP-Servern und der LihFolk-Vault für Obsidian ein.

## Installieren

PowerShell öffnen, einfügen, Enter:

```powershell
irm https://raw.githubusercontent.com/DEIN-GITHUB-NAME/roblox-claude-setup/main/install.ps1 | iex
```

Der Befehl führt ein Skript aus dem Internet aus. Du kannst dir [install.ps1](install.ps1) vorher ansehen.

## Was installiert wird

- **Programme, falls sie fehlen:** Claude Code, Node.js und Obsidian (uv nur, wenn Blender installiert ist)
- **LihFolk Vault V2.5.0** nach `%USERPROFILE%\LihFolk`, direkt vom [offiziellen Repo](https://github.com/lihfolk-cy/v2-vault)
- **Plugins:** `lihfolk`, `check-ui-clean-roblox`, `yt-script`
- **MCP-Server:** Obsidian-Vault, Figma, Meshy und SFXMint, dazu Roblox Studio und Blender, falls vorhanden
- **Anleitung für Claude** in deiner `CLAUDE.md`, damit es die Vault bei Roblox-Aufgaben nutzt. Vorhandener Inhalt bleibt, vorher wird ein Backup angelegt.

## Danach

1. Claude Code neu starten.
2. `/mcp` eingeben und dich bei Figma, Meshy und SFXMint mit deinem eigenen Account anmelden.
3. In Obsidian **Open folder as vault** wählen und `%USERPROFILE%\LihFolk\v2-vault\LihFolk Vault V2` öffnen.

Für Blender brauchst du zusätzlich das Blender-MCP-Add-on in Blender selbst.

Das LihFolk Asset Pack (1,4 GB) ist nicht dabei. Du bekommst es bei den [Releases](https://github.com/lihfolk-cy/v2-vault/releases).

## Lizenzen

- LihFolk Vault und Plugin: © LihFolk, kostenlos nutzbar, Weiterverteilen verboten. Sie liegen deshalb nicht in diesem Repo.
- `check-ui-clean-roblox`: laut eigener Skill-Datei MIT (v1.3.0), Quelle: `github.com/TemporaryLooker22/Check-UI-Clean-Roblox` (am 30.12.2026 nicht öffentlich erreichbar)
- `yt-script`: MIT, © 2026 Jake Schincariol
