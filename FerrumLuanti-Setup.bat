@echo off
setlocal
set "SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "iex ((Get-Content -LiteralPath $env:SELF -Raw) -replace '(?s)^.*?#PS_BEGIN\r?\n', '')"
if errorlevel 1 pause
exit /b
#PS_BEGIN
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$base = Join-Path $env:USERPROFILE 'FerrumLuanti'
New-Item -ItemType Directory -Force -Path $base | Out-Null
Set-Location -LiteralPath $base

function Get-RemoteFile {
    param([string]$Url, [string]$Path)
    $name = [IO.Path]::GetFileName($Path)
    if ((Test-Path -LiteralPath $Path) -and ((Get-Item -LiteralPath $Path).Length -gt 1024)) {
        Write-Host "Using existing $name"
        return
    }
    $part = $Path + '.part'
    if (Test-Path -LiteralPath $part) {
        Write-Host "Resuming $name ($([math]::Round((Get-Item -LiteralPath $part).Length / 1MB, 1)) MB already downloaded)..."
    } else {
        Write-Host "Downloading $name ..."
    }
    $maxTries = 10
    for ($try = 1; $try -le $maxTries; $try++) {
        try {
            $existing = [long]0
            if (Test-Path -LiteralPath $part) { $existing = (Get-Item -LiteralPath $part).Length }
            $req = [Net.HttpWebRequest]::Create($Url)
            $req.UserAgent = 'FerrumLuanti-Setup'
            $req.Timeout = 30000
            $req.ReadWriteTimeout = 60000
            $req.AllowAutoRedirect = $true
            if ($existing -gt 0) { $req.AddRange($existing) }
            $resp = $req.GetResponse()
            try {
                $status = [int]$resp.StatusCode
                $append = ($existing -gt 0 -and $status -eq 206)
                if (-not $append) { $existing = [long]0 }
                $remaining = [long]$resp.ContentLength
                $total = if ($remaining -ge 0) { $existing + $remaining } else { [long]-1 }
                $mode = if ($append) { [IO.FileMode]::Append } else { [IO.FileMode]::Create }
                $fs = New-Object IO.FileStream($part, $mode, [IO.FileAccess]::Write, [IO.FileShare]::None)
                try {
                    $stream = $resp.GetResponseStream()
                    $buf = New-Object byte[] 65536
                    $done = [long]$existing
                    $session = [long]0
                    $sw = [Diagnostics.Stopwatch]::StartNew()
                    $lastPrint = [long]0
                    while (($read = $stream.Read($buf, 0, $buf.Length)) -gt 0) {
                        $fs.Write($buf, 0, $read)
                        $done += $read
                        $session += $read
                        $sec = $sw.Elapsed.TotalSeconds
                        if ($sec -ge 1 -and ($session - $lastPrint) -ge 262144) {
                            $lastPrint = $session
                            $mb = $done / 1MB
                            $speed = ($session / 1MB) / $sec
                            if ($total -gt 0) {
                                $pct = [math]::Min(100, [math]::Floor($done * 100 / $total))
                                $eta = if ($speed -gt 0.01) { [math]::Round((($total - $done) / 1MB) / $speed) } else { -1 }
                                $line = ("  {0:N1}/{1:N1} MB ({2}%)  {3:N2} MB/s" -f $mb, ($total / 1MB), $pct, $speed)
                                if ($eta -ge 0) { $line += ("  ETA {0}s" -f $eta) }
                                Write-Host $line
                            } else {
                                Write-Host ("  {0:N1} MB  {1:N2} MB/s" -f $mb, $speed)
                            }
                        }
                    }
                    $stream.Close()
                } finally { $fs.Close() }
                $got = (Get-Item -LiteralPath $part).Length
                if ($total -gt 0 -and $got -lt $total) { throw "connection closed early at $([math]::Round($got / 1MB, 1)) MB" }
                Move-Item -LiteralPath $part -Destination $Path -Force
                Write-Host ("  done: {0:N1} MB" -f ((Get-Item -LiteralPath $Path).Length / 1MB))
                return
            } finally { $resp.Close() }
        } catch {
            $code = 0
            try { if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode } } catch {}
            if ($code -eq 416 -and (Test-Path -LiteralPath $part) -and ((Get-Item -LiteralPath $part).Length -gt 1024)) {
                Move-Item -LiteralPath $part -Destination $Path -Force
                Write-Host "  already complete: $name"
                return
            }
            if ($try -ge $maxTries) { throw "Download failed after $maxTries attempts: $Url ($($_.Exception.Message))" }
            Write-Host ("  interrupted ({0}); retry {1}/{2} in 3 s..." -f $_.Exception.Message, ($try + 1), $maxTries)
            Start-Sleep -Seconds 3
        }
    }
}

function Expand-ZipTo {
    param([string]$Zip, [string]$Dest)
    if (Test-Path -LiteralPath $Dest) { Remove-Item -LiteralPath $Dest -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $Dest | Out-Null
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($Zip, $Dest)
}

Write-Host ''
Write-Host '=== FerrumLuanti setup (Luanti-based) ==='
Write-Host ''

$root = Join-Path $base 'luanti-5.18.1-win64'
$exe = Join-Path $root 'bin\luanti.exe'
if (-not (Test-Path -LiteralPath $exe)) {
    $zip = Join-Path $base 'luanti-5.18.1-win64.zip'
    Get-RemoteFile 'https://github.com/luanti-org/luanti/releases/download/5.18.1/luanti-5.18.1-win64.zip' $zip
    Write-Host 'Extracting...'
    Expand-ZipTo $zip (Join-Path $base '_tmp')
    Copy-Item -Path (Join-Path $base '_tmp\*') -Destination $base -Recurse -Force
    Remove-Item -LiteralPath (Join-Path $base '_tmp') -Recurse -Force -ErrorAction SilentlyContinue
}
if (-not (Test-Path -LiteralPath $exe)) { throw "luanti.exe not found after extraction: $exe" }

# FerrumLuanti branding/config overlay
$confDir = Join-Path $root 'config'
New-Item -ItemType Directory -Force -Path $confDir | Out-Null
$conf = @"
# FerrumLuanti local config
menu_last_game = minetest
name = FerrumPlayer
enable_damage = true
creative_mode = false
"@
Set-Content -LiteralPath (Join-Path $confDir 'minetest.conf') -Value $conf -Encoding ASCII

$launcher = Join-Path $base 'FerrumLuanti.bat'
$launcherContent = @"
@echo off
cd /d ""%~dp0luanti-5.18.1-win64\bin""
start """" ""luanti.exe"" --config ""..\config\minetest.conf""
"@
Set-Content -LiteralPath $launcher -Value $launcherContent -Encoding ASCII

Write-Host ''
Write-Host 'FerrumLuanti is ready.'
Write-Host "Folder: $base"
Write-Host 'Launching...'
Start-Process -FilePath $exe -ArgumentList @('--config', (Join-Path $confDir 'minetest.conf')) -WorkingDirectory (Split-Path -Path $exe -Parent)
