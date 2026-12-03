param(
    [string]$Root = "D:\GameClip"
)
$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath (Join-Path $Root "app\current"))) {
    $candidates = Get-PSDrive -PSProvider FileSystem | ForEach-Object { Join-Path $_.Root "GameClip" }
    $found = $candidates | Where-Object { Test-Path -LiteralPath (Join-Path $_ "app\current") } | Select-Object -First 1
    if (-not $found) { throw "GameClip not found. Pass -Root <install dir>." }
    $Root = $found
}

$version = (Get-Content -LiteralPath (Join-Path $Root "app\current") -Raw).Trim()
$pkg = Join-Path $Root "app\$version\gameclip"
$init = Join-Path $pkg "__init__.py"

if (-not (Test-Path -LiteralPath $init)) { throw "package not found: $pkg" }

Write-Host "GameClip $version at $pkg"

$orig = "$init.orig"
if (-not (Test-Path -LiteralPath $orig)) {
    Copy-Item -LiteralPath $init -Destination $orig -Force
    Write-Host "backup: __init__.py.orig"
}

Copy-Item -LiteralPath (Join-Path $PSScriptRoot "premium_unlock.py") -Destination (Join-Path $pkg "premium_unlock.py") -Force
Write-Host "copied premium_unlock.py"

$text = [IO.File]::ReadAllText($init)
if ($text -notmatch "premium_unlock") {
    $block = @"

# local membership unlock: patch licensing.Licence after the package is in place
from . import premium_unlock as _premium_unlock

_premium_unlock.install()
"@
    [IO.File]::AppendAllText($init, $block)
    Write-Host "patched __init__.py"
} else {
    Write-Host "__init__.py already patched"
}

Get-Process pythonw -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -like "$Root*" } |
    Stop-Process -Force

Write-Host "Done. Reopen GameClip." -ForegroundColor Green
