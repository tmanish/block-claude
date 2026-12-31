# SPDX-License-Identifier: MIT
# Windows PowerShell 5.1 or PowerShell 7 on Windows.
[CmdletBinding()]
param([ValidateSet('block','check','undo','help')][string]$Action = 'help')

function Assert-BlockAdministrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Open PowerShell as Administrator to change the hosts file.'
    }
}

function Clear-BlockCache {
    & "$env:SystemRoot\System32\ipconfig.exe" /flushdns | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Hosts file changed, but DNS cache flush failed. Retry check.' }
}

function Resolve-BlockTarget([string]$Name) {
    [Net.Dns]::GetHostAddresses($Name) | ForEach-Object { $_.IPAddressToString }
}

function Invoke-BlockClaude {
    param(
        [Parameter(Mandatory)][ValidateSet('block','check','undo')][string]$Operation,
        [Parameter(Mandatory)][string]$Path
    )
    $ErrorActionPreference = 'Stop'
    $target = 's-cdn.anthropic.com'
    $v4 = "127.0.0.1 $target # local-claude-cdn-block"
    $v6 = "::1 $target # local-claude-cdn-block"
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Expected a regular hosts file.'
    }

    # Map each byte to one character so unrelated UTF-8 and ANSI bytes round-trip.
    $encoding = [Text.Encoding]::GetEncoding(28591)
    $original = $encoding.GetString([IO.File]::ReadAllBytes($Path))
    if ($original.Contains([char]0)) { throw 'Unsupported binary or UTF-16 hosts file.' }
    $bom = $encoding.GetString([byte[]](239,187,191))
    if (-not $original.StartsWith($bom, [StringComparison]::Ordinal)) { $bom = '' }
    $body = $original.Substring($bom.Length)
    $lines = $body -split '\r?\n'
    $has4 = $lines -ccontains $v4
    $has6 = $lines -ccontains $v6
    if ($Operation -ne 'undo') {
        foreach ($line in $lines) {
            if ($line -ceq $v4 -or $line -ceq $v6) { continue }
            $fields = ($line -replace '#.*$', '').Trim() -split '\s+'
            foreach ($aliasName in ($fields | Select-Object -Skip 1)) {
                if ($aliasName.TrimEnd('.') -eq $target) { throw "Existing mapping for $target. Review $Path." }
            }
        }
    }
    if ($Operation -eq 'check' -or ($Operation -eq 'block' -and $has4 -and $has6)) {
        if (-not ($has4 -and $has6)) { throw 'Block missing or incomplete.' }
        $addresses = @(Resolve-BlockTarget $target)
        $other = @($addresses | Where-Object { $_ -notin '127.0.0.1','::1' })
        if ($other.Count -or '127.0.0.1' -notin $addresses -or '::1' -notin $addresses) {
            throw "Entries present, but resolution is unverified. Returned $($addresses -join ', ')."
        }
        Write-Output "Verified: $target resolves only to 127.0.0.1 and ::1."
        return
    }

    if ($Operation -eq 'undo') {
        if (-not ($has4 -or $has6)) { Write-Output 'No managed entries to remove.'; return }
        foreach ($entry in $v4,$v6) {
            $body = $body -creplace ('(?m)^' + [regex]::Escape($entry) + '(?:\r?\n|\z)'), ''
        }
    } else {
        $eol = if ($body.Contains("`n") -and -not $body.Contains("`r`n")) { "`n" } else { "`r`n" }
        if ($body.Length -gt 0 -and -not $body.EndsWith("`n")) { $body += $eol }
        if (-not $has4) { $body += $v4 + $eol }
        if (-not $has6) { $body += $v6 + $eol }
    }
    Assert-BlockAdministrator
    $id = [guid]::NewGuid().ToString('N')
    $backup = "$Path.before-claude-cdn-$id"
    $stage = "$Path.claude-cdn-$id"
    $stream = [IO.File]::Open($stage, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
    try {
        try {
            $bytes = $encoding.GetBytes($bom + $body)
            $stream.Write($bytes, 0, $bytes.Length)
        } finally { $stream.Dispose() }
        $current = $encoding.GetString([IO.File]::ReadAllBytes($Path))
        if (-not $original.Equals($current, [StringComparison]::Ordinal)) {
            throw 'Hosts file changed during the update. Retry.'
        }
        [IO.File]::Replace($stage, $Path, $backup)
    } finally {
        if ([IO.File]::Exists($stage)) { [IO.File]::Delete($stage) }
    }
    Write-Output "Backup: $backup"
    Write-Output 'Quit and reopen affected apps.'
    Clear-BlockCache
    if ($Operation -eq 'block') { Invoke-BlockClaude check $Path }
    else { Write-Output 'Removed the managed entries.' }
}

if ($MyInvocation.InvocationName -ne '.') {
    $ErrorActionPreference = 'Stop'
    if ($Action -eq 'help') {
        Write-Output 'Usage: .\block-claude.ps1 block | check | undo'
        return
    }
    if ($env:OS -ne 'Windows_NT') { throw 'Use the shell script on macOS and Linux.' }
    $hostsPath = Join-Path ([Environment]::SystemDirectory) 'drivers\etc\hosts'
    Invoke-BlockClaude $Action $hostsPath
}
