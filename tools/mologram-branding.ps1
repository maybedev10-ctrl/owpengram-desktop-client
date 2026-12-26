#Requires -Version 5.1
<#
  Rebrands the OwpenGram desktop fork to MoloGram WITHOUT touching protocol or
  server-endpoint code. It only edits:
    - Telegram/CMakeLists.txt  (the branding_* block)
    - scripts/windows-installer/*.iss  (the Inno Setup packaging config)
  Everything else (owpengram_servers.cpp paths, /owpengram/server-info, the
  updater, MTProto layer) is left intact so the client keeps talking to gramsrv.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$RepoRoot,
    [string]$AppName = 'MoloGram Desktop',
    [string]$ShortName = 'MoloGram',
    [string]$PackageName = 'MologramDesktop',
    [string]$CompanyName = 'MoloGram',
    [string]$BundleId = 'org.mologram.desktop'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Read-Utf8([string]$p) { [System.IO.File]::ReadAllText($p) }
function Write-Utf8([string]$p, [string]$t) {
    [System.IO.File]::WriteAllText($p, $t, (New-Object System.Text.UTF8Encoding $false))
}

function Set-BrandingVar([ref]$text, [string]$name, [string]$value) {
    $pattern = '(?m)^(\s*set\(' + [regex]::Escape($name) + '\s+)".*?("\s*\))'
    $replacement = ('${1}"' + $value + '"${2}')
    if ($text.Value -notmatch $pattern) {
        Write-Warning "  branding var '$name' not found in CMakeLists.txt - skipped"
        return
    }
    $text.Value = [regex]::Replace($text.Value, $pattern, $replacement)
    Write-Host "  $name = `"$value`""
}

$cmake = Join-Path $RepoRoot 'Telegram\CMakeLists.txt'
if (-not (Test-Path $cmake)) { throw "CMakeLists.txt not found: $cmake" }

Write-Host "== Branding CMakeLists.txt -> $ShortName =="
$t = Read-Utf8 $cmake
Set-BrandingVar ([ref]$t) 'branding_app_name'         $AppName
Set-BrandingVar ([ref]$t) 'branding_short_app_name'   $ShortName
Set-BrandingVar ([ref]$t) 'branding_application_name' $PackageName
Set-BrandingVar ([ref]$t) 'branding_company_name'     $CompanyName
Set-BrandingVar ([ref]$t) 'branding_bundle_identifier' $BundleId
Write-Utf8 $cmake $t

$issDir = Join-Path $RepoRoot 'scripts\windows-installer'
if (Test-Path $issDir) {
    Write-Host "== Branding Inno Setup scripts =="
    Get-ChildItem $issDir -Filter *.iss | ForEach-Object {
        $i = Read-Utf8 $_.FullName
        $i = $i -replace 'OwpenGram', $ShortName
        $i = $i -replace 'Owpengram', $PackageName
        $i = $i -replace 'owpengram', ($BundleId -replace '^org\.', '' -replace '\.desktop$', '')
        Write-Utf8 $_.FullName $i
        Write-Host "  patched $($_.Name)"
    }
} else {
    Write-Warning "  windows-installer not found at $issDir - installer branding not patched (portable exe still fine)"
}

Write-Host "[OK] Rebranded to $ShortName ($AppName)."
