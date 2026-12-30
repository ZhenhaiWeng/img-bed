# img-bed uploader (Windows PowerShell 5.1+)
# Usage: .\tools\upload.ps1 [-Dir blog] [-NoPush] <images...>
param(
  [Parameter(Position = 0, ValueFromRemainingArguments = $true)][string[]]$Files,
  [string]$Dir = "",
  [switch]$NoPush
)

$ErrorActionPreference = "Stop"
$RepoDir = Split-Path -Parent $PSScriptRoot
$GhUser  = "ZhenhaiWeng"
$GhRepo  = "img-bed"
$Branch  = "main"
$Allowed = @("png","jpg","jpeg","gif","webp","svg","avif","bmp","ico")

if (-not $Files -or $Files.Count -eq 0) {
  Write-Host "Usage: .\tools\upload.ps1 [-Dir blog] [-NoPush] <image1> [image2 ...]"
  exit 1
}

$resolved = @()
foreach ($f in $Files) {
  if (Test-Path -LiteralPath $f -PathType Leaf) {
    $resolved += (Resolve-Path -LiteralPath $f).Path
  } else {
    Write-Host "[skip] file not found: $f"
  }
}
if ($resolved.Count -eq 0) { Write-Host "No valid files."; exit 1 }

Push-Location $RepoDir
try {
  $added = @()
  $day = Get-Date -Format "yyyyMMdd"
  $ym  = Get-Date -Format "yyyy/MM"
  $sub = if ($Dir) { "/" + $Dir.Trim("/") } else { "" }
  $relDir = "images/$ym$sub"
  New-Item -ItemType Directory -Force -Path $relDir | Out-Null

  foreach ($src in $resolved) {
    $ext = [IO.Path]::GetExtension($src).TrimStart(".").ToLower()
    if ($Allowed -notcontains $ext) { Write-Host "[skip] unsupported type .$ext : $src"; continue }
    $hash = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash.ToLower().Substring(0, 8)
    $dest = Join-Path $relDir "$day-$hash.$ext"
    if (Test-Path -LiteralPath $dest) {
      if ((Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash) {
        Write-Host "[dup ] $dest"
      } else {
        Copy-Item -LiteralPath $src -Destination $dest -Force
        Write-Host "[copy] $dest"
      }
    } else {
      Copy-Item -LiteralPath $src -Destination $dest
      Write-Host "[copy] $dest"
    }
    $added += ($dest -replace "\\", "/")
  }

  if ($added.Count -eq 0) { Write-Host "Nothing to upload."; exit 1 }

  git add -A images
  git diff --cached --quiet
  if ($LASTEXITCODE -ne 0) {
    git commit -q -m "upload: $(Get-Date -Format 'yyyy-MM-dd') add $($added.Count) image(s)"
    Write-Host "[git ] committed"
  } else {
    Write-Host "[git ] no changes to commit"
  }

  if (-not $NoPush) {
    git push -q origin $Branch
    if ($LASTEXITCODE -ne 0) { Write-Host "[fail] git push failed - check network/proxy"; exit 1 }
    Write-Host "[git ] pushed to $Branch"
  }

  Write-Host ""
  $seen = @{}
  foreach ($d in $added) {
    if ($seen.ContainsKey($d)) { continue }
    $seen[$d] = $true
    $main = "https://gcore.jsdelivr.net/gh/$GhUser/$GhRepo@$Branch/$d"
    Write-Host "== $($d -replace '^images/', '') =="
    Write-Host "  gcore(main): $main"
    Write-Host "  jsDelivr   : https://cdn.jsdelivr.net/gh/$GhUser/$GhRepo@$Branch/$d"
    Write-Host "  ghproxy    : https://ghproxy.net/https://raw.githubusercontent.com/$GhUser/$GhRepo/$Branch/$d"
    Write-Host "  RAW(proxy) : https://github.com/$GhUser/$GhRepo/raw/$Branch/$d"
    Write-Host "  Markdown   : ![]($main)"
    Write-Host ""
  }
} finally {
  Pop-Location
}
