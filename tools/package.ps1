# Builds dist\IcoMender.zip from the committed files.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$zip = Join-Path $repo 'dist\IcoMender.zip'
[void][IO.Directory]::CreateDirectory((Split-Path -Parent $zip))
git -C $repo archive --format=zip --prefix=IcoMender/ -o $zip HEAD IcoMender.cmd IcoMender.ps1 README.md README.ja.md LICENSE
if ($LASTEXITCODE) { throw 'git archive failed' }
(Get-FileHash $zip -Algorithm SHA256).Hash.ToLowerInvariant() + '  IcoMender.zip'
