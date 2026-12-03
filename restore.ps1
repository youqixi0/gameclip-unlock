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
$orig = "$init.orig"

if (Test-Path -LiteralPath $orig) {
    Copy-Item -LiteralPath $orig -Destination $init -Force
    Write-Host "restored __init__.py"
} else {
    Write-Host "no __init__.py.orig, skipped"
}

$unlock = Join-Path $pkg "premium_unlock.py"
if (Test-Path -LiteralPath $unlock) {
    Remove-Item -LiteralPath $unlock -Force
    Write-Host "removed premium_unlock.py"
}

Get-Process pythonw -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -like "$Root*" } |
    Stop-Process -Force

Write-Host "Restored. Reopen GameClip." -ForegroundColor Green
