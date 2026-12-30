<#
  Yoga 7: opens Claude Code at Windows sign-in with instructions fetched from a URL.

  Setup   sign in, fetch the instructions and start with Windows (Remote Control)
  Start   what runs at every sign-in
  Token   create a one-year OAuth token and keep it encrypted on this PC
  Job     run the instructions once with that token, unattended
  Remove  undo everything this script saved
#>
param(
    [ValidateSet('Setup', 'Start', 'Token', 'Job', 'Remove')][string]$Action = 'Setup',
    [string]$Url = 'https://zoeleu.github.io/nb/INSTRUCTIONS.md',
    [string]$Folder = 'C:\TesteYoga',
    [string]$Name = 'Teste Yoga 7'
)
$ErrorActionPreference = 'Stop'
$script = Join-Path $Folder 'notebook.ps1'
$instructions = Join-Path $Folder 'INSTRUCTIONS.md'
$tokenFile = Join-Path $Folder 'token.dat'

function Get-Launcher { Join-Path ([Environment]::GetFolderPath('Startup')) 'claude-yoga.cmd' }

function Assert-Claude {
    if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
        throw 'Claude Code is not installed. Run: irm https://claude.ai/install.ps1 | iex   then open a new terminal.'
    }
}

function Get-Instructions([int]$Tries = 10, [int]$Wait = 6) {
    if ($Url -notmatch '^https://') { throw 'The instructions address must start with https://' }
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    for ($i = 1; ; $i++) {
        try {
            # No redirects: only this exact address may supply instructions.
            $r = Invoke-WebRequest -Uri $Url -UseBasicParsing -MaximumRedirection 0 -TimeoutSec 20
            break
        } catch {
            if ($i -ge $Tries) { throw "Could not fetch $Url : $($_.Exception.Message)" }
            Start-Sleep -Seconds $Wait   # Wi-Fi may still be connecting
        }
    }
    $text = [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray()).TrimStart([char]0xFEFF)
    if (-not $text.Trim()) { throw 'The instructions file is empty.' }
    if ($text.Length -gt 65536) { throw 'The instructions file is larger than 64 KB.' }
    if ($text -match '^\s*<(!doctype|html)') { throw 'The address returned a web page, not a Markdown file.' }
    [IO.File]::WriteAllText($instructions, $text, (New-Object Text.UTF8Encoding $false))
    Write-Host "Instructions saved, SHA-256 $((Get-FileHash $instructions).Hash)"
}

$prompt = 'Read INSTRUCTIONS.md in this folder and follow it. Work only in this folder.'
New-Item -ItemType Directory -Force $Folder | Out-Null

switch ($Action) {
    'Setup' {
        Assert-Claude
        if ($PSCommandPath -and $PSCommandPath -ne $script) { Copy-Item $PSCommandPath $script -Force }
        # Remote Control needs this full sign-in. The long-lived token can't open it.
        Remove-Item Env:CLAUDE_CODE_OAUTH_TOKEN -ErrorAction SilentlyContinue
        claude auth status | Out-Null
        if ($LASTEXITCODE -ne 0) {
            claude auth login
            if ($LASTEXITCODE -ne 0) { throw 'The sign-in did not finish.' }
        }
        $cmd = "@echo off`r`npowershell -NoProfile -NoExit -ExecutionPolicy Bypass -File ""$script"" -Action Start -Url ""$Url"" -Folder ""$Folder"" -Name ""$Name""`r`n"
        [IO.File]::WriteAllText((Get-Launcher), $cmd, [Text.Encoding]::Default)
        Write-Host 'Claude Code will now open at every Windows sign-in.'
        & $script -Action Start -Url $Url -Folder $Folder -Name $Name
    }
    'Start' {
        Assert-Claude
        Remove-Item Env:CLAUDE_CODE_OAUTH_TOKEN -ErrorAction SilentlyContinue
        Get-Instructions
        Set-Location $Folder
        # Manual mode: whatever isn't read-only asks for approval, here or on the phone.
        claude --remote-control $Name --permission-mode manual $prompt
    }
    'Token' {
        Assert-Claude
        claude setup-token
        $secret = Read-Host 'Paste the token here (it stays hidden)' -AsSecureString
        $plain = (New-Object Net.NetworkCredential '', $secret).Password -replace '\s', ''
        if ($plain -notlike 'sk-ant-oat*') { throw 'That does not look like a Claude Code OAuth token.' }
        # Encrypted by Windows: only this user on this PC can read it.
        ConvertTo-SecureString $plain -AsPlainText -Force | ConvertFrom-SecureString | Set-Content $tokenFile
        $plain = $null
        Clear-Host
        Write-Host 'Token saved, encrypted. Never send it in a chat or put it at the instructions address.'
    }
    'Job' {
        Assert-Claude
        if (-not (Test-Path $tokenFile)) { throw 'No token yet. Run this script with -Action Token first.' }
        Get-Instructions
        Set-Location $Folder
        $log = Join-Path $Folder ("job-{0:yyyyMMdd-HHmmss}.log" -f (Get-Date))
        try {
            $env:CLAUDE_CODE_OAUTH_TOKEN = (New-Object Net.NetworkCredential '', (Get-Content $tokenFile | ConvertTo-SecureString)).Password
            # Nobody can approve here, so anything outside this list is refused.
            claude -p $prompt --permission-mode dontAsk --allowedTools 'Read' 'Edit(./**)' 'PowerShell(Get-*)' 'PowerShell(powercfg /batteryreport *)' | Tee-Object -FilePath $log
        } finally {
            Remove-Item Env:CLAUDE_CODE_OAUTH_TOKEN -ErrorAction SilentlyContinue
        }
        Write-Host "Saved in $log"
    }
    'Remove' {
        Remove-Item (Get-Launcher), $tokenFile -ErrorAction SilentlyContinue
        if (Get-Command claude -ErrorAction SilentlyContinue) { claude auth logout }
        Write-Host "Removed the auto-start, the token and the sign-in. $Folder and its reports are still there."
        Write-Host 'If you made a token, also revoke it in your Claude account.'
    }
}
