# box installer for Windows (PowerShell 5.1 or 7, x64 or arm64): picks the binary for this CPU, checks it against
# SHA256SUMS and puts it at %USERPROFILE%\.local\bin\box.exe, adding that folder to the user's PATH.
# Usage (PowerShell): irm https://xenobox.dev/install.ps1 | iex
# Usage (cmd):        powershell -ExecutionPolicy Bypass -c "irm https://xenobox.dev/install.ps1 | iex"
# The same two routes as install.sh: from xenobox.dev the binary comes from the npm package @xenoci/box, read straight from
# the npm registry (no Node needed; the tarball is checked against the registry's sha512 before the binary inside is
# checked against SHA256SUMS); from another server (dev, a self-hosted box) it comes from that server's /download.
# $env:BOX_VERSION pins a version (default latest), $env:BOX_INSTALL_DIR changes the folder.
# Installed from another server, its API address goes to %APPDATA%\box\api so box talks to the server it came from; from
# xenobox.dev no address is written and an earlier one is removed (box's default, api.xenobox.dev, is used).
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
# irm | iex runs in the user's own shell: exit would close their window, so it throws there and exits only from a file.
$fromFile = [bool]$PSCommandPath

function Fail([string]$msg, [int]$code) {
  [Console]::Error.WriteLine("box: $msg")
  if ($fromFile) { exit $code } else { throw "box: $msg" }
}

$origin = if ($env:BOX_ORIGIN) { $env:BOX_ORIGIN } else { 'https://xenobox.dev' }
$origin = $origin.TrimEnd('/')
$version = if ($env:BOX_VERSION) { $env:BOX_VERSION } else { 'latest' }
$dir = if ($env:BOX_INSTALL_DIR) { $env:BOX_INSTALL_DIR } else { Join-Path $env:USERPROFILE '.local\bin' }

# PROCESSOR_ARCHITEW6432 is the real CPU when a 32-bit PowerShell runs on 64-bit Windows.
$cpu = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
switch ($cpu) {
  'AMD64' { $arch = 'x86_64' }
  'ARM64' { $arch = 'arm64' }
  default { Fail "this CPU is not supported ($cpu)" 2 }
}
$name = "box-windows-$arch.exe"
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("box-install-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp | Out-Null
function Get-File([string]$url, [string]$out) { Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $out }
function Get-Hash([string]$file, [string]$algo) { (Get-FileHash -Algorithm $algo -LiteralPath $file).Hash.ToLowerInvariant() }

try {
  if ($origin -eq 'https://xenobox.dev' -or $origin -eq 'https://xenoci.com') {
    $registry = if ($env:BOX_NPM_REGISTRY) { $env:BOX_NPM_REGISTRY.TrimEnd('/') } else { 'https://registry.npmjs.org' }
    try { $meta = Invoke-RestMethod -UseBasicParsing -Uri "$registry/@xenoci/box/$version" } catch { Fail "could not reach $registry (@xenoci/box@$version)" 3 }
    $version = $meta.version; $tarball = $meta.dist.tarball; $integrity = [string]$meta.dist.integrity
    if (-not $version -or -not $tarball -or -not $integrity.StartsWith('sha512-')) { Fail "unexpected answer from $registry for @xenoci/box" 3 }
    $tgz = Join-Path $tmp 'box.tgz'
    try { Get-File $tarball $tgz } catch { Fail "download failed ($tarball)" 3 }
    $want = -join ([Convert]::FromBase64String($integrity.Substring(7)) | ForEach-Object { $_.ToString('x2') })
    if ((Get-Hash $tgz 'SHA512') -ne $want) { Fail "checksum mismatch for $tarball, not installed" 3 }
    # tar.exe ships with Windows 10 1803 and later.
    & tar.exe -xzf $tgz -C $tmp "package/vendor/$name" 'package/vendor/SHA256SUMS' 2>$null
    if ($LASTEXITCODE -ne 0) { Fail "$name is not in @xenoci/box@$version" 3 }
    Move-Item (Join-Path $tmp "package\vendor\$name") (Join-Path $tmp $name)
    Move-Item (Join-Path $tmp 'package\vendor\SHA256SUMS') (Join-Path $tmp 'SHA256SUMS')
  } else {
    if ($version -eq 'latest') {
      try { $version = ([string](Invoke-RestMethod -UseBasicParsing -Uri "$origin/download/latest")).Trim() } catch { Fail "could not reach $origin" 3 }
    }
    try { Get-File "$origin/download/$version/$name" (Join-Path $tmp $name) } catch { Fail "download failed ($origin/download/$version/$name)" 3 }
    try { Get-File "$origin/download/$version/SHA256SUMS" (Join-Path $tmp 'SHA256SUMS') } catch { Fail 'could not fetch SHA256SUMS' 3 }
  }

  $want = $null
  foreach ($line in Get-Content -LiteralPath (Join-Path $tmp 'SHA256SUMS')) {
    $f = $line -split '\s+'
    if ($f.Count -ge 2 -and ($f[1] -eq $name -or $f[1] -eq "*$name")) { $want = $f[0].ToLowerInvariant() }
  }
  if (-not $want -or $want -ne (Get-Hash (Join-Path $tmp $name) 'SHA256')) { Fail "checksum mismatch for $name, not installed" 3 }

  New-Item -ItemType Directory -Force -Path $dir | Out-Null
  $target = Join-Path $dir 'box.exe'
  # A running box.exe (an agent's MCP server) cannot be overwritten but can be renamed out of the way.
  if (Test-Path -LiteralPath $target) {
    $old = "$target.old"
    Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue
    try { Move-Item -LiteralPath $target $old -Force } catch { Fail "cannot replace $target (close programs using box and run this again)" 2 }
  }
  Move-Item -LiteralPath (Join-Path $tmp $name) $target

  $conf = if ($env:BOX_CONFIG_DIR) { $env:BOX_CONFIG_DIR } elseif ($env:XDG_CONFIG_HOME) { Join-Path $env:XDG_CONFIG_HOME 'box' } else { Join-Path $env:APPDATA 'box' }
  New-Item -ItemType Directory -Force -Path $conf | Out-Null
  if ($origin -eq 'https://xenobox.dev' -or $origin -eq 'https://xenoci.com') {
    Remove-Item -LiteralPath (Join-Path $conf 'api') -Force -ErrorAction SilentlyContinue
    $api = 'https://api.xenobox.dev/api'
  } else {
    $api = "$origin/api"
    [IO.File]::WriteAllText((Join-Path $conf 'api'), "$api`n")
  }

  # The user PATH (registry), so new PowerShell and cmd windows find box; this window gets it too.
  $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
  $parts = @($userPath -split ';' | Where-Object { $_ })
  if ($parts -notcontains $dir) { [Environment]::SetEnvironmentVariable('Path', (($parts + $dir) -join ';'), 'User'); $added = $true }
  if (@($env:Path -split ';') -notcontains $dir) { $env:Path = "$env:Path;$dir" }
  Write-Output "box $version installed at $target (API $api)"
  if ($added) { Write-Output "added $dir to your PATH; windows opened before this one need a restart to see box" }
} finally {
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
