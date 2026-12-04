$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$fromFile = [bool]$PSCommandPath

function Fail([string]$msg, [int]$code) {
  [Console]::Error.WriteLine("box: $msg")
  if ($fromFile) { exit $code } else { throw "box: $msg" }
}

$origin = if ($env:BOX_ORIGIN) { $env:BOX_ORIGIN } else { 'https://xenoci.com' }
$origin = $origin.TrimEnd('/')
$version = if ($env:BOX_VERSION) { $env:BOX_VERSION } else { 'latest' }
$dir = if ($env:BOX_INSTALL_DIR) { $env:BOX_INSTALL_DIR } else { Join-Path $env:USERPROFILE '.local\bin' }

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
  if ($origin -eq 'https://xenoci.com') {
    $registry = if ($env:BOX_NPM_REGISTRY) { $env:BOX_NPM_REGISTRY.TrimEnd('/') } else { 'https://registry.npmjs.org' }
    try { $meta = Invoke-RestMethod -UseBasicParsing -Uri "$registry/@xenoci/box/$version" } catch { Fail "could not reach $registry (@xenoci/box@$version)" 3 }
    $version = $meta.version; $tarball = $meta.dist.tarball; $integrity = [string]$meta.dist.integrity
    if (-not $version -or -not $tarball -or -not $integrity.StartsWith('sha512-')) { Fail "unexpected answer from $registry for @xenoci/box" 3 }
    $tgz = Join-Path $tmp 'box.tgz'
    try { Get-File $tarball $tgz } catch { Fail "download failed ($tarball)" 3 }
    $want = -join ([Convert]::FromBase64String($integrity.Substring(7)) | ForEach-Object { $_.ToString('x2') })
    if ((Get-Hash $tgz 'SHA512') -ne $want) { Fail "checksum mismatch for $tarball, not installed" 3 }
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
  if (Test-Path -LiteralPath $target) {
    $old = "$target.old"
    Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue
    try { Move-Item -LiteralPath $target $old -Force } catch { Fail "cannot replace $target (close programs using box and run this again)" 2 }
  }
  Move-Item -LiteralPath (Join-Path $tmp $name) $target

  $conf = if ($env:BOX_CONFIG_DIR) { $env:BOX_CONFIG_DIR } elseif ($env:XDG_CONFIG_HOME) { Join-Path $env:XDG_CONFIG_HOME 'box' } else { Join-Path $env:APPDATA 'box' }
  New-Item -ItemType Directory -Force -Path $conf | Out-Null
  if ($origin -eq 'https://xenoci.com') {
    Remove-Item -LiteralPath (Join-Path $conf 'api') -Force -ErrorAction SilentlyContinue
    $api = 'https://api.xenoci.com/api'
  } else {
    $api = "$origin/api"
    [IO.File]::WriteAllText((Join-Path $conf 'api'), "$api`n")
  }

  $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
  $parts = @($userPath -split ';' | Where-Object { $_ })
  if ($parts -notcontains $dir) { [Environment]::SetEnvironmentVariable('Path', (($parts + $dir) -join ';'), 'User'); $added = $true }
  if (@($env:Path -split ';') -notcontains $dir) { $env:Path = "$env:Path;$dir" }
  Write-Output "box $version installed at $target (API $api)"
  if ($added) { Write-Output "added $dir to your PATH; windows opened before this one need a restart to see box" }
} finally {
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
