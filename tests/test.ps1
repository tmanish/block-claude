$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\..\block-claude.ps1"
function Assert-BlockAdministrator { }
function Clear-BlockCache { }
function Resolve-BlockTarget { $script:answers }
function Assert-True($Value, $Message) { if (-not $Value) { throw $Message } }
function Expect-Failure($Operation, $Message) {
    try { Invoke-BlockClaude $Operation $file }
    catch { if ($_.Exception.Message -notmatch $Message) { throw }; return }
    throw "Expected failure running $Operation"
}
$script:answers = @('127.0.0.1','::1')
$dir = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($dir) | Out-Null
$file = Join-Path $dir 'hosts'
$utf8 = [Text.UTF8Encoding]::new($true)
$v4 = '127.0.0.1 s-cdn.anthropic.com # local-claude-cdn-block'
try {
    [IO.File]::WriteAllText($file, "# caf$([char]233)`r`n127.0.0.1 localhost`r`n", $utf8)
    $before = (Get-FileHash $file).Hash
    Expect-Failure check 'missing'
    Invoke-BlockClaude block $file
    Invoke-BlockClaude check $file
    Invoke-BlockClaude block $file
    $backups = @(Get-ChildItem "$file.before-*")
    Assert-True ($backups.Count -eq 1) 'Repeat run made another backup.'
    Assert-True ((Get-FileHash $backups[0].FullName).Hash -eq $before) 'Incorrect backup.'
    $script:answers += '192.0.2.1'
    Expect-Failure check 'unverified'
    $script:answers = @('::1','127.0.0.1')
    Invoke-BlockClaude undo $file
    Invoke-BlockClaude undo $file
    Assert-True ((Get-FileHash $file).Hash -eq $before) 'UTF-8 BOM or CRLF changed.'
    [IO.File]::WriteAllText($file, "$v4`n# preserve`n")
    Expect-Failure check 'incomplete'
    Invoke-BlockClaude block $file
    [IO.File]::AppendAllText($file, "127.0.0.1 unrelated.example`n")
    Invoke-BlockClaude undo $file
    Assert-True ([IO.File]::ReadAllText($file) -ceq "# preserve`n127.0.0.1 unrelated.example`n") 'Unrelated changes lost.'
    [IO.File]::WriteAllText($file, "192.0.2.1 alias S-CDN.ANTHROPIC.COM. # custom")
    Expect-Failure block 'Existing mapping'
    [IO.File]::WriteAllText($file, '127.0.0.1 localhost')
    Invoke-BlockClaude block $file
    Assert-True ([IO.File]::ReadAllText($file).StartsWith("127.0.0.1 localhost`r`n")) 'Missing newline.'
    Write-Output 'Windows fixture tests passed.'
} finally {
    [IO.Directory]::Delete($dir, $true)
}
