#requires -Version 5.1
<#
.SYNOPSIS
    GMM Installer / Updater (by DASKR).

.DESCRIPTION
    Installs the latest GMM release from GitHub for the current Windows user.

    Install location : %APPDATA%\gmm
    PATH             : User PATH only (never edits Machine/System PATH)
    Manual commands  : gmm-man and gmmhelp (added to the PowerShell profile)

    IMPORTANT: PowerShell already has a built-in 'man' command (it calls
    help / Get-Help). 'man gmm' does NOT open the GMM manual, and this
    installer does not override 'man'. Use 'gmm-man' or 'gmmhelp'.

.PARAMETER Force
    Reinstall even if the latest version is already installed.
#>

[CmdletBinding()]
param(
    [switch]$Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # much faster downloads on 5.1

$ApiUrl       = 'https://api.github.com/repos/DASKR515/C-minus-minus/releases/latest'
$UserAgent    = 'GMM-Installer-by-DASKR'
$InstallDir   = Join-Path $env:APPDATA 'gmm'
$VersionFile  = Join-Path $InstallDir 'version.txt'
$ProfilePath  = $PROFILE.CurrentUserAllHosts
$ProfileStart = '# >>> GMM MANUAL (managed by install-gmm.ps1) >>>'
$ProfileEnd   = '# <<< GMM MANUAL (managed by install-gmm.ps1) <<<'

function Write-Banner([string]$Version) {
    # The art is stored as Base64 so the script file stays pure ASCII.
    $data = -join @(
        '4qO/4qCb4qCb4qCb4qCb4qC74qGG4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA'
        '4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA'
        '4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCACuKgm+Kim+Kjv+Kgi+KigOKhvuKgg+KggOKggOKg'
        'gOKggOKigOKjpOKjpOKgpOKgpOKjpOKjpOKjgOKjgOKjgOKjoOKgtuKhtuKjpOKjgOKjoOKgvuKh'
        't+KjpuKjgOKjpOKjpOKhpOKgpOKgpuKipOKjpOKjhOKhgOKggOKioOKhtuKituKhhOKggOKggAri'
        'oqDioZ/ioIHio7Tio7/ioqTioYTio7TiorbioLbioYbioIjiorfioYDioIDioIDioIDioIDiooDi'
        'o63io6vioLXioKXioL3io4Tio53ioLXioo3io5jio4TioLPio6Tio4DioIDioIDiooDioaTioIri'
        'o73ioIHioIDioLjio4fioIDior/ioIDioIAK4qC44qK34qO04qOk4qGk4qC+4qCH4qO94qCL4qC8'
        '4qO34qCA4qCI4qK34qGE4qKA4qOk4qG24qCL4qCA4qOA4qGE4qCk4qCA4qGy4qGG4qCA4qCA4qCI'
        '4qCZ4qGE4qCY4qKu4qKz4qG04qCv4qOA4qKg4qGP4qCA4qCA4qCA4qK74qCA4qK44qCH4qCACuKg'
        'gOKggOKggOKggOKggOKggOKggOKgmeKgm+Kgi+KgieKigOKjtOKgn+KgieKir+KhnuKhoOKisuKg'
        'ieKjvOKggOKggOKhsOKggeKhh+KigOKit+KggOKjhOKiteKggOKgiOKhn+KihOKggOKggOKgmeKi'
        't+KjpOKjpOKjpOKhv+KiouKhv+KggOKggArioIDioIDioIDioIDioIDioIDioIDioIDioIDioIDi'
        'o6DioJ/ioJHioIrioIHiobzio4zioqDior/iorjiorjioYDiorDioIHiobjioYfiobjio7jiorDi'
        'oojioJjioYTioIDiorjioIDioqPioYDioIDioIjioq7ioqLio4/io6Tiob7ioIPioIDioIAK4qCA'
        '4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qKw4qOv4qO04qCe4qGg4qO84qCB4qGY4qO+4qCP4qO/'
        '4qKH4qOz4qO44qOe4qOA4qKx4qOn4qOL4qOe4qGc4qKz4qGH4qCA4qK44qCA4qKG4qKn4qCA4qCw'
        '4qOE4qKP4qKn4qO+4qCB4qCA4qCA4qCACuKggOKggOKggOKggOKggOKggOKggOKggOKggOKgiOKi'
        'ueKhj+KisOKggeKhu+KggOKhn+Khj+KgieKggOKjgOKggOKggOKggOKggOKjgOKggeKggOKgieKg'
        'm+KiveKgh+KggOKjvOKhhuKgiOKhhuKgg+KggOKhj+Kgu+KjvuKjveKjh+KhgOKggOKggArioIDi'
        'oIDioIDioIDioIDioIDioIDioIDioIDioIDiorjioIHioYfioIDioYfioYTio7/ioLfioL/ioL/i'
        'oJvioIDioIDioIDioIDioJvioLvioL/ioL/ioL/ioZziooDiobTioZ/iorjio7jiobzioIDioIDi'
        'oYfioIDioZ7ioYbiorvioJnioqbioIAK4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qK4'
        '4qG24qKA4qO84qO/4qOs4qO94qCn4qCs4qCH4qCA4qCA4qCA4qCA4qCA4qCA4qKe4qOv4qOt4qK6'
        '4qOU4qOq4qO+4qOk4qC64qGH4qKz4qCA4qKg4qOn4qG+4qCb4qCb4qC74qC24qCe4qCBCuKggOKg'
        'gOKggOKggOKggOKggOKggOKggOKggOKggOKgmOKgt+Kiv+Kgn+KgieKhgOKgiOKipuKhgOKggOKg'
        'gOKjoOKgluKgkuKgkuKipOKhgOKggOKigOKhvOKgv+Kih+Kho+KirOKjtuKgt+Kiv+KjpOKhvuKg'
        'geKggOKggOKggOKggOKggOKggOKggArioIDioIDioIDioIDioIDioIDioIDioIDioIDioIDioIDi'
        'oIDioJjioLfioL7ioLfioJbioJvioJvioLLioLbioL/ioKTio6TioKTioKTiorfio7bioIvioIDi'
        'oIDioIDio7HioJ7ioIHioIDioIjioInioIDioIDioIDioIDioIDioIDioIDioIDioIAK4qCA4qCA'
        '4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA4qCA'
        '4qCA4qCA4qCA4qCA4qCA4qCA4qCJ4qCb4qCT4qCS4qCa4qCL4qCA4qCA4qCA4qCA4qCA4qCA4qCA'
        '4qCA4qCA4qCA4qCA4qCA4qCA4qCA'
    )
    try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }
    $art = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($data))
    $colors = 'Magenta', 'Magenta', 'Blue', 'Cyan', 'Green'
    $rows = $art -split "`n"

    Write-Host ''
    for ($i = 0; $i -lt $rows.Count; $i++) {
        $color = $colors[[int][Math]::Floor($i * $colors.Count / $rows.Count)]
        Write-Host $rows[$i] -ForegroundColor $color
    }

    $line = '=' * 40
    Write-Host "   <$line>" -ForegroundColor DarkCyan
    Write-Host '     C-- ' -ForegroundColor White -NoNewline
    Write-Host '>> Toolchain Installer   ' -ForegroundColor Gray -NoNewline
    Write-Host " $Version " -ForegroundColor Black -BackgroundColor Yellow
    Write-Host '     crafted by ' -ForegroundColor DarkGray -NoNewline
    Write-Host 'DASKR' -ForegroundColor Magenta
    Write-Host "   <$line>" -ForegroundColor DarkCyan
    Write-Host ''
}

function Write-Step([int]$Number, [string]$Text) {
    $bar = ([string][char]0x2588 * $Number) + ([string][char]0x2591 * (5 - $Number))
    Write-Host "  $bar " -ForegroundColor Cyan -NoNewline
    Write-Host $Text -ForegroundColor Yellow
}

function Get-Asset($Release, [string]$Name) {
    $found = @($Release.assets | Where-Object { $_.name -ieq $Name })
    if ($found.Count -ne 1) {
        throw "Release asset '$Name' was not found exactly once."
    }
    return $found[0]
}

function Save-Asset($Asset, [string]$Path) {
    Write-Host "  Downloading $($Asset.name) ($([Math]::Round($Asset.size / 1MB, 2)) MB)" -ForegroundColor DarkGray
    if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
        # Shows progress; gives up if under 1 KB/s for 30 seconds, then retries.
        & curl.exe -L --fail --progress-bar --connect-timeout 20 --speed-limit 1024 --speed-time 30 `
            --retry 3 -A $UserAgent -o $Path $Asset.browser_download_url
        if ($LASTEXITCODE -ne 0) {
            throw "$($Asset.name): download failed (curl exit code $LASTEXITCODE). Check your connection or VPN."
        }
    }
    else {
        Invoke-WebRequest -Uri $Asset.browser_download_url -OutFile $Path `
            -Headers @{ 'User-Agent' = $UserAgent } -UseBasicParsing -TimeoutSec 120
    }

    $length = (Get-Item -LiteralPath $Path).Length
    if ($length -eq 0 -or $length -ne [int64]$Asset.size) {
        throw "$($Asset.name): size does not match GitHub release metadata."
    }

    $digest = $Asset.PSObject.Properties['digest']
    if ($digest -and $digest.Value -like 'sha256:*') {
        $actual = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
        if ($actual -ne $digest.Value.Substring(7)) {
            throw "$($Asset.name): SHA-256 mismatch."
        }
    }
    else {
        Write-Warning "$($Asset.name): no SHA-256 published, only the size was checked."
    }
}

function Send-EnvironmentChanged {
    try {
        if (-not ('Gmm.Native' -as [type])) {
            Add-Type -Namespace Gmm -Name Native -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Auto, SetLastError = true)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam,
    string lParam, uint flags, uint timeout, out UIntPtr result);
'@
        }
        $result = [UIntPtr]::Zero
        # HWND_BROADCAST, WM_SETTINGCHANGE, SMTO_ABORTIFHUNG
        [void][Gmm.Native]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero,
            'Environment', 2, 5000, [ref]$result)
    }
    catch {
        Write-Warning 'Could not notify Windows about the PATH change. Sign out and in if gmm is not found.'
    }
}

function Add-UserPathEntry([string]$Entry) {
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
    $added = $false
    try {
        # Any read error stops here, so existing PATH data is never overwritten.
        $oldPath = ''
        $kind = [Microsoft.Win32.RegistryValueKind]::ExpandString
        if ($key.GetValueNames() -contains 'Path') {
            $oldPath = [string]$key.GetValue('Path', '',
                [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            $kind = $key.GetValueKind('Path')
        }

        $wanted = $Entry.TrimEnd('\')
        $present = @($oldPath -split ';' | Where-Object {
            [Environment]::ExpandEnvironmentVariables($_.Trim()).TrimEnd('\') -ieq $wanted
        }).Count -gt 0

        if (-not $present) {
            $newPath = if ($oldPath) { $oldPath.TrimEnd(';') + ';' + $Entry } else { $Entry }
            $key.SetValue('Path', $newPath, $kind)
            $added = $true
        }
    }
    finally {
        $key.Close()
    }

    if (@($env:Path -split ';' | ForEach-Object { $_.TrimEnd('\') }) -notcontains $Entry.TrimEnd('\')) {
        $env:Path = $env:Path.TrimEnd(';') + ';' + $Entry
    }
    if ($added) { Send-EnvironmentChanged }
    return $added
}

function Test-ProfileAllowed {
    # Look at the saved policy, not the temporary -ExecutionPolicy of this process.
    foreach ($scope in 'MachinePolicy', 'UserPolicy', 'CurrentUser', 'LocalMachine') {
        $policy = [string](Get-ExecutionPolicy -Scope $scope)
        if ($policy -ne 'Undefined') {
            return $policy -notin 'Restricted', 'AllSigned'
        }
    }
    return $false
}

function Install-GmmProfileCommand {
    # Single-quoted: nothing is escaped or expanded, and no user path is embedded.
    $body = @'
# Note: 'man' is already a built-in PowerShell command (help / Get-Help).
# It does not read gmm.1, so GMM provides gmm-man and gmmhelp instead.
function global:gmm-man {
    $manual = Join-Path $env:APPDATA 'gmm\gmm.1'
    if (-not (Test-Path -LiteralPath $manual -PathType Leaf)) {
        Write-Error "GMM manual not found: $manual"
        return
    }

    $clean = {
        param($s)
        $s -replace '\\f[BRIP]', '' -replace '\\\((em|en)', '-' -replace '\\&', '' -replace '\\-', '-' -replace '\\e', '\'
    }

    foreach ($line in Get-Content -LiteralPath $manual -Encoding UTF8) {
        if ($line -match '^\.(SH|SS)\s+(.*)$') {
            $title = & $clean $Matches[2].Trim('"')
            Write-Host ''
            Write-Host $title -ForegroundColor Cyan
        }
        elseif ($line -match '^\.(BR|BI|IB|RB|IR|RI)\s+(.*)$') {
            # Alternating-font macros join their arguments without spaces.
            $parts = [regex]::Matches($Matches[2], '"([^"]*)"|(\S+)') |
                ForEach-Object { $_.Groups[1].Value + $_.Groups[2].Value }
            Write-Host (& $clean ($parts -join ''))
        }
        elseif ($line -match '^\.(B|I|SM|SB|IP)\s+(.*)$') {
            Write-Host (& $clean ($Matches[2] -replace '"', ''))
        }
        elseif ($line -match '^\.(PP|P|LP|sp|br|TP|TQ)(\s|$)') {
            Write-Host ''
        }
        elseif ($line -notmatch '^\.') {
            Write-Host (& $clean $line)
        }
    }
}
function global:gmmhelp { gmm-man }
'@
    $block = "$ProfileStart`r`n$body`r`n$ProfileEnd"

    $folder = Split-Path -Parent $ProfilePath
    if (-not (Test-Path -LiteralPath $folder)) {
        New-Item -ItemType Directory -Path $folder -Force | Out-Null
    }

    # Keep the file's encoding. Latin-1 keeps every byte of a BOM-less file as is.
    $encoding = [Text.Encoding]::GetEncoding(28591)
    $text = ''
    if (Test-Path -LiteralPath $ProfilePath) {
        $bytes = [IO.File]::ReadAllBytes($ProfilePath)
        $head = [BitConverter]::ToString($bytes)
        if ($head.StartsWith('EF-BB-BF'))  { $encoding = New-Object Text.UTF8Encoding $true }
        elseif ($head.StartsWith('FF-FE')) { $encoding = [Text.Encoding]::Unicode }
        elseif ($head.StartsWith('FE-FF')) { $encoding = [Text.Encoding]::BigEndianUnicode }
        $text = [IO.File]::ReadAllText($ProfilePath, $encoding)
    }

    $start = $text.IndexOf($ProfileStart)
    $end = $text.IndexOf($ProfileEnd)
    if ($start -ge 0 -and $end -gt $start) {
        $newText = $text.Substring(0, $start) + $block + $text.Substring($end + $ProfileEnd.Length)
    }
    elseif ($start -ge 0 -or $end -ge 0) {
        throw "The GMM block in $ProfilePath is damaged. Remove it and run the installer again."
    }
    else {
        $newText = $text + "`r`n" + $block + "`r`n"
    }

    if ($newText -ceq $text) { return $false }
    if ($text) { Copy-Item -LiteralPath $ProfilePath -Destination "$ProfilePath.gmm.bak" -Force }
    [IO.File]::WriteAllText($ProfilePath, $newText, $encoding)
    return $true
}

function Install-GmmFiles($Release) {
    $workDir = Join-Path ([IO.Path]::GetTempPath()) ('gmm-install-' + [Guid]::NewGuid().ToString('N'))
    $keepWorkDir = $false
    New-Item -ItemType Directory -Path "$workDir\stage", "$workDir\backup" -Force | Out-Null

    try {
        Write-Step 2 'Downloading and verifying files...'
        $names = 'gmm.exe', 'gmm.1'
        foreach ($name in $names) {
            Save-Asset (Get-Asset $Release $name) "$workDir\stage\$name"
        }

        $exe = [IO.File]::ReadAllBytes("$workDir\stage\gmm.exe")
        if ($exe.Length -lt 2 -or $exe[0] -ne 0x4D -or $exe[1] -ne 0x5A) {
            throw 'gmm.exe is not a valid Windows executable.'
        }

        Write-Step 3 'Installing files (with rollback)...'
        New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
        $touched = @()
        try {
            foreach ($name in $names) {
                if (Test-Path -LiteralPath "$InstallDir\$name") {
                    Move-Item -LiteralPath "$InstallDir\$name" -Destination "$workDir\backup\$name" -Force
                }
                $touched += $name
                Move-Item -LiteralPath "$workDir\stage\$name" -Destination "$InstallDir\$name" -Force
            }
        }
        catch {
            foreach ($name in $touched) {
                try {
                    if (Test-Path -LiteralPath "$InstallDir\$name") {
                        Remove-Item -LiteralPath "$InstallDir\$name" -Force
                    }
                    if (Test-Path -LiteralPath "$workDir\backup\$name") {
                        Move-Item -LiteralPath "$workDir\backup\$name" -Destination "$InstallDir\$name" -Force
                    }
                }
                catch {
                    $keepWorkDir = $true
                    Write-Warning "Could not restore $name. Backup kept in: $workDir\backup"
                }
            }
            throw
        }

        Set-Content -LiteralPath $VersionFile -Value $Release.tag_name -Encoding UTF8
    }
    finally {
        if (-not $keepWorkDir) {
            Remove-Item -LiteralPath $workDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

try {
    [Net.ServicePointManager]::SecurityProtocol =
        [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    Write-Host '  Connecting to GitHub...' -ForegroundColor DarkGray
    $release = Invoke-RestMethod -Uri $ApiUrl -Headers @{
        'User-Agent' = $UserAgent
        'Accept'     = 'application/vnd.github+json'
    }
    Write-Banner $release.tag_name
    Write-Step 1 "Latest release found: $($release.tag_name)"

    $upToDate = (Test-Path -LiteralPath "$InstallDir\gmm.exe") -and
                (Test-Path -LiteralPath "$InstallDir\gmm.1") -and
                (Test-Path -LiteralPath $VersionFile) -and
                ([string](Get-Content -LiteralPath $VersionFile -Raw)).Trim() -eq $release.tag_name

    if ($upToDate -and -not $Force) {
        Write-Host '        Already up to date (use -Force to reinstall).' -ForegroundColor Green
    }
    else {
        Install-GmmFiles $release
    }

    Write-Step 4 'Checking User PATH...'
    $pathAdded = Add-UserPathEntry $InstallDir

    Write-Step 5 'Configuring manual commands...'
    $manualReady = $false
    if (-not (Test-ProfileAllowed)) {
        Write-Warning 'Your execution policy blocks profile scripts, so gmm-man was not added.'
        Write-Warning 'To allow it: Set-ExecutionPolicy -Scope CurrentUser RemoteSigned   then run this again.'
    }
    else {
        try {
            [void](Install-GmmProfileCommand)
            $manualReady = $true
        }
        catch {
            Write-Warning "Profile not updated: $($_.Exception.Message)"
        }
    }

    Write-Host ''
    Write-Host '  GMM is ready.' -ForegroundColor Green
    Write-Host "  Version    : $($release.tag_name)"
    Write-Host "  Location   : $InstallDir"
    Write-Host "  PATH added : $pathAdded"
    Write-Host ''
    Write-Host '  Open a NEW PowerShell window, then run:' -ForegroundColor Cyan
    Write-Host '    gmm --help'
    if ($manualReady) {
        Write-Host '    gmm-man      (or: gmmhelp)'
    }
    Write-Host ''
    Write-Host "  NOTE: 'man' already exists in PowerShell (help / Get-Help)." -ForegroundColor Magenta
    Write-Host "        'man gmm' will NOT open the GMM manual." -ForegroundColor Magenta
    Write-Host ''
}
catch {
    Write-Host ''
    Write-Host "  Installation failed: $($_.Exception.Message)" -ForegroundColor Red
    # 'exit' would close the window when the script is run through iex.
    if ($PSCommandPath) { exit 1 }
}
