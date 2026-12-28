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
    [string]$Mode,
    # Prüfbau: spielt sich selbst (tests\probe.scar). Danach ohne -Probe neu bauen.
    [switch]$Probe,
    # Mit -Probe: nur Nachschub, Kampf, Bündnis und Sieg, etwa zwei Minuten.
    [switch]$Fight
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
# Jeder Spielmodus ist eine .rdo. Darin steht, welches Skript er startet; der
# Editor legt es unter assets\scar ab.
$modes = @(Get-ChildItem -Path (Join-Path $assets 'scar\winconditions') -Filter '*.rdo' -File -ErrorAction SilentlyContinue)
if ($Mode) { $modes = @($modes | Where-Object { $_.BaseName -eq $Mode }) }
if ($modes.Count -ne 1) {
    throw "Gesucht ist genau ein Spielmodus (.rdo) in assets\scar\winconditions, gefunden: $($modes.Count). Projektart muss 'Game Mode' sein. Bei mehreren hilft -Mode <Name>."
}
$rdo = New-Object Xml.XmlDocument
$rdo.PreserveWhitespace = $true
$rdo.LoadXml([IO.File]::ReadAllText($modes[0].FullName))
$entry = $rdo.SelectSingleNode('/DataWarehouse/DataObject[@Type="WinCondition"]/DataProperty[@Name="m_scarWinConditionFile"]/@Value')
if (-not $entry -or -not $entry.Value) { throw "In $($modes[0].Name) steht kein Skript (m_scarWinConditionFile)." }
$script = Join-Path $assets "scar\$($entry.Value).scar"
if (-not (Test-Path -LiteralPath $script)) { throw "Das Skript des Spielmodus fehlt: $script" }
$database = Join-Path $assets "locdb\$name.locdb"
if (-not (Test-Path -LiteralPath $database)) { throw "Die Textdatenbank fehlt: $database" }
$languages = [IO.File]::ReadAllText($database)
# Die erste Sprache ist die, in der das Projekt angelegt wurde.
$main = [regex]::Match($languages, '<Locale>.*?<Name>([^<]*)</Name>', 'Singleline').Groups[1].Value
if ($main -notin 'de', 'en') { throw "Das Projekt ist in der Sprache '$main' angelegt. Der Mod bringt nur Deutsch und Englisch mit: Lege es im Editor mit 'Deutsch' oder 'English' neu an." }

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
$entryText = [IO.File]::ReadAllText((Join-Path $source 'scar\winconditions\eor.scar'))
$probeFile = Join-Path $assets 'scar\eor\eor_probe.scar'
if ($Probe) {
    $probeText = [IO.File]::ReadAllText((Join-Path (Split-Path $PSScriptRoot) 'tests\probe.scar'))
    if ($Fight) { $probeText = $probeText.Replace('only = nil', 'only = "kampf"') }
    Save-Text $probeFile $probeText $plain
    $entryText = $entryText -replace '(import\("eor/eor_ui\.scar"\))', "`$1`nimport(`"eor/eor_probe.scar`")"
}
elseif ((Test-Path -LiteralPath $probeFile) -and $PSCmdlet.ShouldProcess($probeFile, 'Prüfskript entfernen')) {
    Remove-Item -LiteralPath $probeFile
}
Save-Text $script $entryText $plain

# Der Spielmodus. Die Beispieloption der Vorlage hätte bei uns keine Wirkung,
# und als Beschreibung zeigt er die des Mods (Text 2).
$changed = $false
$sample = $rdo.SelectSingleNode('//DataProperty[@Name="m_optionSections"][DataObject/DataProperty[@Name="m_key" and @Value="economy_section"]]')
if ($sample -and $sample.SelectNodes('DataObject').Count -eq 1) {
    while ($sample.HasChildNodes) { $null = $sample.RemoveChild($sample.FirstChild) }
    $sample.IsEmpty = $true
    $changed = $true
}
$tooltip = $rdo.SelectSingleNode('/DataWarehouse/DataObject[@Type="WinCondition"]/DataProperty[@Name="m_feDescriptionTooltip"]/DataObject/DataProperty[@Name="m_locStringKey"]')
if ($tooltip -and $tooltip.GetAttribute('Value') -eq '0') { $tooltip.SetAttribute('Value', '2'); $changed = $true }
if ($changed) { Save-Text $modes[0].FullName $rdo.OuterXml.Replace(' />', '/>') $plain }

# Sprachen. Der Editor trägt nur die beim Anlegen gewählte ein.
foreach ($locale in @(@('de', 'Deutsch'), @('en', 'Englisch'))) {
    if ($languages -notmatch "<Name>$($locale[0])</Name>") {
        $languages = $languages.Replace("`t</Locales>", "`t`t<Locale>`n`t`t`t<DisplayName>$($locale[1])</DisplayName>`n`t`t`t<EngineName i:nil=`"true`" />`n`t`t`t<Name>$($locale[0])</Name>`n`t`t</Locale>`n`t</Locales>")
    }
}
Save-Text $database $languages $marked

# Texte. Zeilen des Projekts mit Nummern, die wir nicht benutzen, bleiben. Die
# Hauptsprache hat andere Spalten als eine Übersetzung.
function Format-Cell([string]$Value) { if ($Value -match '[",\r\n]') { '"' + $Value.Replace('"', '""') + '"' } else { $Value } }
function Save-Table([string]$Path, $Columns, $Rows) {
    $lines = @($Columns -join ',') + @($Rows | Sort-Object { [int]$_.ID } | ForEach-Object { $row = $_; ($Columns | ForEach-Object { Format-Cell $row.$_ }) -join ',' })
    Save-Text $Path (($lines -join "`r`n") + "`r`n") $marked
}
# Beschreibung im Spiel und im Mod-Portal. Das Portal hat kein Feld für die Version.
# Welche Sprache es anderen zeigt, ist unklar, darum steht überall beides.
$version = '0.1'
$about = "Version $version, early release. A game mode with the rules of Empires of Revelation: assign workers with one click, reserve troops or train them continuously, form alliances mid-game, defend your last Town Center. For the English, French, Holy Roman Empire and Byzantines. Only tested against AI opponents so far. Source and feedback: https://github.com/TonyR600/empires-of-revelation-aoe4 - DEUTSCH: Spielmodus mit den Regeln von Empires of Revelation. Arbeiter per Klick verteilen, Truppen vormerken oder dauerhaft ausbilden, mitten im Spiel Bündnisse schließen, das letzte Dorfzentrum verteidigen. Bisher nur gegen Computergegner getestet."
function Read-Table([string]$Path) { if (Test-Path -LiteralPath $Path) { Import-Csv -LiteralPath $Path -Encoding UTF8 } }

$other = if ($main -eq 'de') { 'en' } else { 'de' }
$ours = @(Read-Table (Join-Path $source "locdb\eor_$main.csv"))
$taken = @{}; foreach ($row in $ours) { $taken[$row.ID] = $true }
$target = Join-Path $assets "locdb\${name}_$main.csv"
$rows = @(Read-Table $target | Where-Object { -not $taken.ContainsKey($_.ID) }) + $ours
foreach ($row in $rows) { if ($row.Notes -eq 'Mod description.') { $row.Text = $about; $description = $row.ID } }
Save-Table $target @('ID', 'Pipeline', 'PipelineStage', 'Notes', 'TranslationNotes', 'Tags', 'Text') $rows

$target = Join-Path $assets "locdb\${name}_$other.csv"
$known = @{}
foreach ($row in @(Read-Table $target)) { if ($row.TranslatedText) { $known[$row.ID] = $row.TranslatedText } }
foreach ($row in @(Read-Table (Join-Path $source "locdb\eor_$other.csv"))) { $known[$row.ID] = $row.Text }
if ($description) { $known[$description] = $about }
$rows = foreach ($row in $rows) {
    # Titel und Beispieltexte der Vorlage haben keine Übersetzung.
    $translated = if ($known.ContainsKey($row.ID)) { $known[$row.ID] }
        else { $row.Text }
    [pscustomobject]@{ ID = $row.ID; SourceText = $row.Text; TranslatedText = $translated }
}
Save-Table $target @('ID', 'SourceText', 'TranslatedText') $rows

# Titelbild im Spiel und im Mod-Portal, 1920 x 1080.
$picture = Join-Path $source 'mod.png'
$target = Join-Path $assets 'mod.png'
if ((Test-Path -LiteralPath $target) -and (Get-FileHash $target).Hash -ne (Get-FileHash $picture).Hash -and $PSCmdlet.ShouldProcess($target, 'Ersetzen, alte Fassung sichern')) {
    $keep = Join-Path $backup 'assets\mod.png'
    $null = New-Item -ItemType Directory -Force -Path (Split-Path $keep)
    Copy-Item -LiteralPath $target -Destination $keep
    Copy-Item -LiteralPath $picture -Destination $target
}

Write-Output "Fertig: '$name', Spielmodus '$($modes[0].BaseName)', Kennung $($id.ToString('N'))."
Write-Output 'Weiter im Editor: Projekt neu laden, Texte in der .locdb prüfen, dann bauen.'
if (Test-Path -LiteralPath $backup) { Write-Output "Alte Fassungen: $backup" }
