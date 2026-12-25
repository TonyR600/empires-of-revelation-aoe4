<#
Kopiert die Skripte und Texte dieses Mods in ein Projekt, das du im
Content Editor angelegt hast.

  powershell -ExecutionPolicy Bypass -File tools\install.ps1 -Project "C:\Pfad\zum\Projekt"

Ersetzte Dateien liegen danach im Projekt unter eor-backup. Mit -WhatIf zeigt
das Skript nur, was es täte.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$Project,
    # Nur nötig, wenn das Projekt mehrere Spielmodi enthält.
    [string]$Mode
)
$ErrorActionPreference = 'Stop'
$source = Join-Path (Split-Path $PSScriptRoot) 'assets'
$plain = New-Object System.Text.UTF8Encoding $false
$marked = New-Object System.Text.UTF8Encoding $true

if (-not (Test-Path -LiteralPath $Project)) { throw "Ordner nicht gefunden: $Project" }
$root = (Resolve-Path -LiteralPath $Project).ProviderPath
if (Test-Path -LiteralPath $root -PathType Leaf) { $root = Split-Path $root }
if (Test-Path -LiteralPath (Join-Path $root 'EssenceEditor.exe')) { throw 'Das ist der Spielordner. Gemeint ist der Ordner deines Mod-Projekts.' }
$found = @(Get-ChildItem -LiteralPath $root -Filter '*.aoe4mod' -File)
if ($found.Count -ne 1) { throw "Hier muss genau eine .aoe4mod-Datei liegen, gefunden: $($found.Count). Lege zuerst im Editor ein Projekt an." }
$name = $found[0].BaseName

[xml]$xml = [IO.File]::ReadAllText($found[0].FullName)
$id = [guid]::Empty
if (-not [guid]::TryParse([string]$xml.DocumentElement.ID, [ref]$id) -or $id -eq [guid]::Empty) { throw 'In der .aoe4mod-Datei steht keine gültige ID.' }

$assets = Join-Path $root 'assets'
$modes = Join-Path $assets 'scar\winconditions'
$scripts = @(Get-ChildItem -Path $modes -Filter '*.scar' -File -ErrorAction SilentlyContinue)
if ($Mode) { $scripts = @($scripts | Where-Object { $_.BaseName -eq $Mode }) }
if ($scripts.Count -ne 1) {
    throw "Gesucht ist genau ein Spielmodus-Skript in assets\scar\winconditions, gefunden: $($scripts.Count). Projektart muss 'Game Mode' sein. Bei mehreren hilft -Mode <Name>."
}

$backup = Join-Path $root ('eor-backup\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
function Save-Text([string]$Path, [string]$Text, $Encoding) {
    if (Test-Path -LiteralPath $Path) {
        if ([IO.File]::ReadAllText($Path) -ceq $Text) { return }
        if ($PSCmdlet.ShouldProcess($Path, 'Ersetzen, alte Fassung sichern')) {
            $keep = Join-Path $backup $Path.Substring($root.Length).TrimStart('\')
            $null = New-Item -ItemType Directory -Force -Path (Split-Path $keep)
            Copy-Item -LiteralPath $Path -Destination $keep
            [IO.File]::WriteAllText($Path, $Text, $Encoding)
        }
    }
    elseif ($PSCmdlet.ShouldProcess($Path, 'Anlegen')) {
        $null = New-Item -ItemType Directory -Force -Path (Split-Path $Path)
        [IO.File]::WriteAllText($Path, $Text, $Encoding)
    }
}

# Skripte. Der Einstieg bekommt den Namen, auf den der Spielmodus schon zeigt.
foreach ($file in Get-ChildItem -Path (Join-Path $source 'scar\eor') -Filter '*.scar') {
    $text = [IO.File]::ReadAllText($file.FullName)
    if ($file.Name -eq 'eor_guid.scar') { $text = $text -replace '0{32}', $id.ToString('N') }
    Save-Text (Join-Path $assets "scar\eor\$($file.Name)") $text $plain
}
Save-Text $scripts[0].FullName ([IO.File]::ReadAllText((Join-Path $source 'scar\winconditions\eor.scar'))) $plain

# Texte. Zeilen des Projekts mit Nummern, die wir nicht benutzen, bleiben.
function Format-Cell([string]$Value) { if ($Value -match '[",\r\n]') { '"' + $Value.Replace('"', '""') + '"' } else { $Value } }
$columns = 'ID', 'Pipeline', 'PipelineStage', 'Notes', 'TranslationNotes', 'Tags', 'Text'
foreach ($language in 'de', 'en') {
    $ours = @(Import-Csv -LiteralPath (Join-Path $source "locdb\eor_$language.csv") -Encoding UTF8)
    $target = Join-Path $assets "locdb\${name}_$language.csv"
    $rows = @()
    if (Test-Path -LiteralPath $target) {
        $taken = @{}; foreach ($row in $ours) { $taken[$row.ID] = $true }
        $rows = @(Import-Csv -LiteralPath $target -Encoding UTF8 | Where-Object { -not $taken.ContainsKey($_.ID) })
    }
    $lines = @($columns -join ',') + @(($rows + $ours) | Sort-Object { [int]$_.ID } | ForEach-Object { $row = $_; ($columns | ForEach-Object { Format-Cell $row.$_ }) -join ',' })
    Save-Text $target (($lines -join "`r`n") + "`r`n") $marked
}

Write-Output "Fertig: '$name', Spielmodus '$($scripts[0].BaseName)', Kennung $($id.ToString('N'))."
Write-Output 'Weiter im Editor: Projekt neu laden, Texte in der .locdb prüfen, dann bauen.'
if (Test-Path -LiteralPath $backup) { Write-Output "Alte Fassungen: $backup" }
