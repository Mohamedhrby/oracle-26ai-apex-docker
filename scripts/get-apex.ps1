# Windows PowerShell version of get-apex.sh: download Oracle APEX, verify it
# against Oracle's published SHA256, and unzip it to .\apex.
#
#   .\scripts\get-apex.ps1              # edition from .env (APEX_EDITION), default full
#   .\scripts\get-apex.ps1 -Edition en
param([ValidateSet('full', 'en', '')][string]$Edition = '')
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)

$ApexVersion = '26.2'
# From oracle.com/tools/downloads/apex-downloads (files re-released 2026-10-09).
$Sha = @{
  full = '50e27e5451435aa79205acbcd22ee44353d36d96768634695eb01b93fa02d782'
  en   = '9b94ef21c2c33bb4a48488e44435d528768944af68e12002751fe70891c44e01'
}

if (-not $Edition -and (Test-Path .env)) {
  $line = Select-String -Path .env -Pattern '^APEX_EDITION=(.*)$' | Select-Object -First 1
  if ($line) { $Edition = $line.Matches[0].Groups[1].Value.Trim() }
}
if (-not $Edition) { $Edition = 'full' }
$Zip = if ($Edition -eq 'en') { "apex_${ApexVersion}_en.zip" } else { "apex_${ApexVersion}.zip" }

New-Item -ItemType Directory -Force downloads | Out-Null
$Target = Join-Path downloads $Zip
if (-not (Test-Path $Target)) {
  Write-Host "-> Downloading $Zip ..."
  $ProgressPreference = 'SilentlyContinue'   # the progress bar makes Invoke-WebRequest ~10x slower
  Invoke-WebRequest "https://download.oracle.com/otn_software/apex/$Zip" -OutFile "$Target.part"
  Move-Item "$Target.part" $Target
}

Write-Host '-> Verifying SHA256 ...'
$Actual = (Get-FileHash $Target -Algorithm SHA256).Hash.ToLower()
if ($Actual -ne $Sha[$Edition]) {
  throw "SHA256 mismatch for ${Zip}: expected $($Sha[$Edition]), got $Actual. Delete $Target and try again."
}

Write-Host '-> Unzipping to .\apex ...'
if (Test-Path apex.new) { Remove-Item -Recurse -Force apex.new }
# tar.exe ships with Windows 10 1803+ and is many times faster than
# Expand-Archive on a release with thousands of files.
if (Get-Command tar.exe -ErrorAction SilentlyContinue) {
  New-Item -ItemType Directory apex.new | Out-Null
  tar.exe -xf $Target -C apex.new
  if ($LASTEXITCODE -ne 0) { throw "tar failed to extract $Target" }
} else {
  Expand-Archive $Target -DestinationPath apex.new
}
if (Test-Path apex) { Remove-Item -Recurse -Force apex }
Move-Item apex.new\apex apex
Remove-Item -Recurse -Force apex.new

Write-Host "OK: APEX $ApexVersion ($Edition) is ready in .\apex"
Write-Host 'Next: docker compose up -d   (first start installs ORDS + APEX: 15-25 minutes)'
