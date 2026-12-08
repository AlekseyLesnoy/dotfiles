#Requires -Version 7.0
# scripts/pick-optional-packages.ps1
# Interactive picker for `optional: true` winget packages in packages/*.yaml.
# Saves picks to -PicksFile, one ID per line; "!ID" marks a package you said no to.
# Run by the install script (only when something hasn't been decided yet) and by dotfiles-pick.
# Exit codes: 0 saved or nothing to ask, 1 cancelled, 2 no interactive console.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string[]]$YamlFiles,
    [string]$PicksFile = (Join-Path $HOME '.config\dotfiles\optional-packages.txt'),
    # Only open the picker when some optional package has no saved answer yet
    [switch]$OnlyIfNeeded,
    # Tests only: key names to feed instead of reading the console
    [string[]]$TestKeys
)

$ErrorActionPreference = 'Stop'

# pwsh -File passes "a,b,c" as one string
$YamlFiles = @($YamlFiles | ForEach-Object { $_ -split ',' } | Where-Object { $_ })

# ─── Load optional packages ──────────────────────────────────────────────────
$items = [System.Collections.Generic.List[object]]::new()
foreach ($file in $YamlFiles) {
    if (-not (Test-Path $file)) { Write-Warning "Not found: $file"; continue }
    $group = [IO.Path]::GetFileNameWithoutExtension($file)
    $json = yq e -o=json '[.winget.packages[] | select(.optional == true)]' $file
    foreach ($p in @($json | ConvertFrom-Json)) {
        $items.Add([pscustomobject]@{ Id = $p.id; Desc = "$($p.desc)"; Url = "$($p.url)"; Group = $group })
    }
}
if ($items.Count -eq 0) {
    if (-not $OnlyIfNeeded) { Write-Host "No optional packages in: $($YamlFiles -join ', ')" }
    exit 0
}

# ─── Load saved answers ──────────────────────────────────────────────────────
$cmp      = [StringComparer]::OrdinalIgnoreCase
$picked   = [System.Collections.Generic.HashSet[string]]::new($cmp)
$declined = [System.Collections.Generic.HashSet[string]]::new($cmp)
$hasFile  = Test-Path $PicksFile
if ($hasFile) {
    foreach ($line in Get-Content $PicksFile) {
        $l = $line.Trim()
        if (-not $l -or $l.StartsWith('#')) { continue }
        if ($l.StartsWith('!')) { [void]$declined.Add($l.Substring(1)) } else { [void]$picked.Add($l) }
    }
}
$newIds = [System.Collections.Generic.HashSet[string]]::new($cmp)
foreach ($it in $items) {
    if (-not ($picked.Contains($it.Id) -or $declined.Contains($it.Id))) { [void]$newIds.Add($it.Id) }
}
if ($OnlyIfNeeded -and $newIds.Count -eq 0) { exit 0 }

if (-not $TestKeys -and ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected)) {
    Write-Warning "No interactive console; skipping optional package picker. Run dotfiles-pick later."
    exit 2
}

# Saved answers stay; packages without an answer start ticked
$selected = [System.Collections.Generic.HashSet[string]]::new($cmp)
foreach ($it in $items) {
    if (-not $declined.Contains($it.Id)) { [void]$selected.Add($it.Id) }
}

# ─── UI ──────────────────────────────────────────────────────────────────────
$e      = [char]27
$dim    = "$e[2m"
$rst    = "$e[0m"
$green  = "$e[32m"
$cyan   = "$e[36m"
$ul     = "$e[4m"
$inv    = "$e[7m"
# Nerd Font glyphs (escapes, raw private-use chars get lost in editors)
$boxOn   = [char]::ConvertFromUtf32(0xF0132)  # nf-md-checkbox_marked
$boxOff  = [char]::ConvertFromUtf32(0xF0131)  # nf-md-checkbox_blank_outline
$caret   = [char]::ConvertFromUtf32(0xF054)   # nf-fa-chevron_right
$idWidth = ($items.Id | Measure-Object -Maximum -Property Length).Maximum + 2

$query     = ''
$cursor    = 0
$top       = 0
$lastLines = 0
$keyIndex  = 0

function Get-Filtered {
    if (-not $query) { return @($items) }
    return @($items | Where-Object { "$($_.Id) $($_.Desc) $($_.Group)" -like "*$query*" })
}

function Get-WindowSize {
    try { return @([Console]::WindowWidth, [Console]::WindowHeight) } catch { return @(100, 30) }
}

function Get-ViewHeight {
    $h = (Get-WindowSize)[1]
    # 9 fixed lines: title, search, hints, blank, more-indicator, blank, selected, 2 spare
    return [Math]::Max(5, $h - 9)
}

function Show-Picker {
    $width, $null = Get-WindowSize
    $filtered = Get-Filtered
    if ($script:cursor -ge $filtered.Count) { $script:cursor = [Math]::Max(0, $filtered.Count - 1) }

    # Display rows: a header per YAML group, then its items
    $rows = [System.Collections.Generic.List[object]]::new()
    $cursorRow = 0
    $lastGroup = $null
    for ($i = 0; $i -lt $filtered.Count; $i++) {
        $it = $filtered[$i]
        if ($it.Group -ne $lastGroup) {
            $rows.Add([pscustomobject]@{ Header = $it.Group; Index = -1 })
            $lastGroup = $it.Group
        }
        if ($i -eq $script:cursor) { $cursorRow = $rows.Count }
        $rows.Add([pscustomobject]@{ Header = $null; Index = $i })
    }

    $view = Get-ViewHeight
    if ($cursorRow -lt $script:top) { $script:top = $cursorRow }
    # Keep the group header visible when the cursor is on a group's first item
    if ($cursorRow -gt 0 -and $rows[$cursorRow - 1].Header -and $script:top -eq $cursorRow) { $script:top = $cursorRow - 1 }
    if ($cursorRow -ge $script:top + $view) { $script:top = $cursorRow - $view + 1 }
    $script:top = [Math]::Max(0, [Math]::Min($script:top, [Math]::Max(0, $rows.Count - $view)))
    $end = [Math]::Min($rows.Count, $script:top + $view)

    $title = '── Optional packages '
    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add($title + ('─' * [Math]::Max(3, [Math]::Min(60, $width - 1) - $title.Length)))
    $lines.Add("${dim}Search:${rst} $query$inv $rst")
    $lines.Add("${dim}↑↓ move, space select, ctrl+a select all, type to search, enter confirm, esc cancel${rst}")
    $lines.Add('')

    $descWidth = [Math]::Max(10, $width - $idWidth - 12)
    for ($r = $script:top; $r -lt $end; $r++) {
        $row = $rows[$r]
        if ($row.Header) { $lines.Add("  ${dim}── $($row.Header)${rst}"); continue }
        $it   = $filtered[$row.Index]
        $isCursor = $row.Index -eq $script:cursor
        $mark = if ($selected.Contains($it.Id)) { "${green}$boxOn${rst}" } else { "${dim}$boxOff${rst}" }
        $pointer = if ($isCursor) { "${cyan}$caret${rst}" } else { ' ' }
        $id   = if ($isCursor) { "$ul$($it.Id)$rst" } else { $it.Id }
        $pad  = ' ' * ($idWidth - $it.Id.Length)
        $desc = if ($it.Desc.Length -gt $descWidth) { $it.Desc.Substring(0, $descWidth - 1) + '…' } else { $it.Desc }
        # OSC 8 hyperlink: Ctrl+click the description in Windows Terminal
        if ($it.Url) { $desc = "$e]8;;$($it.Url)$e\$desc$e]8;;$e\" }
        $tag  = if ($hasFile -and $newIds.Contains($it.Id)) { " ${green}new${rst}" } else { '' }
        $lines.Add("$pointer $mark $id$pad$dim$desc$rst$tag")
    }
    if ($filtered.Count -eq 0) { $lines.Add("  ${dim}No matches${rst}") }

    $hiddenBefore = @($rows | Select-Object -First $script:top | Where-Object { -not $_.Header }).Count
    $hiddenAfter  = @($rows | Select-Object -Skip $end | Where-Object { -not $_.Header }).Count
    $more = @()
    if ($hiddenBefore -gt 0) { $more += "↑ $hiddenBefore more" }
    if ($hiddenAfter -gt 0)  { $more += "↓ $hiddenAfter more" }
    $lines.Add($(if ($more) { "${dim}$($more -join '  ')${rst}" } else { '' }))
    $lines.Add('')

    $labels = @($items | Where-Object { $selected.Contains($_.Id) } | ForEach-Object Id)
    if ($labels.Count -eq 0) {
        $lines.Add("${dim}Selected: (none)${rst}")
    } elseif ($labels.Count -le 3) {
        $lines.Add("${green}Selected:${rst} $($labels -join ', ')")
    } else {
        $lines.Add("${green}Selected:${rst} $(($labels[0..2]) -join ', ') +$($labels.Count - 3) more")
    }

    $out = [Text.StringBuilder]::new()
    if ($script:lastLines -gt 0) { [void]$out.Append("$e[$($script:lastLines)F") } else { [void]$out.Append("`r") }
    [void]$out.Append("$e[0J")
    [void]$out.Append($lines -join "`n")
    [Console]::Write($out.ToString())
    $script:lastLines = $lines.Count - 1
}

function Read-PickerKey {
    if (-not $TestKeys) { return [Console]::ReadKey($true) }
    if ($script:keyIndex -ge $TestKeys.Count) { return [ConsoleKeyInfo]::new([char]13, 'Enter', $false, $false, $false) }
    $k = $TestKeys[$script:keyIndex++]
    switch ($k) {
        'CtrlA'  { return [ConsoleKeyInfo]::new([char]1, 'A', $false, $false, $true) }
        'Space'  { return [ConsoleKeyInfo]::new(' ', 'Spacebar', $false, $false, $false) }
        'Enter'  { return [ConsoleKeyInfo]::new([char]13, 'Enter', $false, $false, $false) }
        'Esc'    { return [ConsoleKeyInfo]::new([char]27, 'Escape', $false, $false, $false) }
        { $_.Length -eq 1 } { return [ConsoleKeyInfo]::new([char]$k, 'NoName', $false, $false, $false) }
        default  { return [ConsoleKeyInfo]::new([char]0, [ConsoleKey]$k, $false, $false, $false) }
    }
}

$confirmed = $false
# The console code page can't show arrows or Nerd Font glyphs; use UTF-8 while the picker is up
$prevEncoding = [Console]::OutputEncoding
[Console]::OutputEncoding = [Text.Encoding]::UTF8
[Console]::Write("$e[?25l")
try {
    while ($true) {
        Show-Picker
        $key = Read-PickerKey
        $filtered = Get-Filtered
        $view = Get-ViewHeight
        if ($key.Key -eq 'A' -and ($key.Modifiers -band [ConsoleModifiers]::Control)) {
            $allOn = @($filtered | Where-Object { -not $selected.Contains($_.Id) }).Count -eq 0
            foreach ($it in $filtered) { if ($allOn) { [void]$selected.Remove($it.Id) } else { [void]$selected.Add($it.Id) } }
            continue
        }
        switch ($key.Key) {
            'UpArrow'   { $cursor = [Math]::Max(0, $cursor - 1) }
            'DownArrow' { $cursor = [Math]::Min([Math]::Max(0, $filtered.Count - 1), $cursor + 1) }
            'PageUp'    { $cursor = [Math]::Max(0, $cursor - $view) }
            'PageDown'  { $cursor = [Math]::Min([Math]::Max(0, $filtered.Count - 1), $cursor + $view) }
            'Home'      { $cursor = 0 }
            'End'       { $cursor = [Math]::Max(0, $filtered.Count - 1) }
            'Spacebar'  {
                if ($filtered.Count -gt 0) {
                    $id = $filtered[$cursor].Id
                    if (-not $selected.Remove($id)) { [void]$selected.Add($id) }
                }
            }
            'Enter'     { $confirmed = $true }
            'Escape'    { if ($query) { $query = ''; $cursor = 0; $top = 0 } else { $confirmed = $false; $query = $null } }
            'Backspace' { if ($query) { $query = $query.Substring(0, $query.Length - 1); $cursor = 0; $top = 0 } }
            default     {
                if (-not [char]::IsControl($key.KeyChar)) { $query += $key.KeyChar; $cursor = 0; $top = 0 }
            }
        }
        if ($confirmed -or $null -eq $query) { break }
    }
} finally {
    [Console]::Write("$e[?25h`n")
    [Console]::OutputEncoding = $prevEncoding
}

if (-not $confirmed) {
    Write-Host "Cancelled, nothing saved."
    exit 1
}

# ─── Save ────────────────────────────────────────────────────────────────────
$offered = [System.Collections.Generic.HashSet[string]]::new([string[]]$items.Id, $cmp)
$out = [System.Collections.Generic.List[string]]::new()
$out.Add('# Optional packages for this machine. Change with dotfiles-pick. "!" = not wanted.')
foreach ($it in $items) { $out.Add($(if ($selected.Contains($it.Id)) { $it.Id } else { "!$($it.Id)" })) }
# Keep answers for packages from YAMLs not enabled right now
foreach ($id in $picked)   { if (-not $offered.Contains($id)) { $out.Add($id) } }
foreach ($id in $declined) { if (-not $offered.Contains($id)) { $out.Add("!$id") } }
New-Item -ItemType Directory -Path (Split-Path $PicksFile) -Force | Out-Null
Set-Content -Path $PicksFile -Value $out
Write-Host "Saved $($selected.Count) of $($items.Count) optional packages to $PicksFile"
exit 0
