# Sets up Tailscale on this PC. Asks for admin by itself. Contains no keys: it asks for one.
$u = 'https://zoeleu.github.io/nb/install.ps1'
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    Start-Process powershell -Verb RunAs -ArgumentList "-NoExit -ExecutionPolicy Bypass -Command `"irm $u | iex`""
    return
}
Set-ExecutionPolicy RemoteSigned -Scope LocalMachine -Force -ErrorAction SilentlyContinue
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'
$ProgressPreference = 'SilentlyContinue'
$msi = Join-Path $env:TEMP 'tailscale.msi'
Write-Host 'Downloading Tailscale, about 170 MB...'
Invoke-WebRequest -UseBasicParsing 'https://pkgs.tailscale.com/stable/tailscale-setup-latest-amd64.msi' -OutFile $msi
$p = Start-Process msiexec -Wait -PassThru -ArgumentList '/i', $msi, '/qn', '/norestart'
if ($p.ExitCode -notin 0, 3010) { throw "The Tailscale installer failed with code $($p.ExitCode)" }
$key = [Net.NetworkCredential]::new('', (Read-Host 'Auth key (hidden), or Enter for a login link' -AsSecureString)).Password
$a = @('up', '--hostname=yoga7', '--unattended')
if ($key) { $a += "--auth-key=$key" }
& (Join-Path $env:ProgramFiles 'Tailscale\tailscale.exe') $a
