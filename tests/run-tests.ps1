# Tests for IcoMender. No extra modules, no network, no Steam needed.
# Everything happens in a temporary folder. Run with powershell.exe (5.1) and pwsh (7):
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests\run-tests.ps1

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$script = Join-Path $repo 'IcoMender.ps1'
$root = Join-Path ([IO.Path]::GetTempPath()) ('icomender test ' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$failures = 0
$passed = 0

function Check {
    param([string]$Name, [bool]$Condition)
    if ($Condition) { $script:passed++; Write-Host "  ok    $Name" }
    else { $script:failures++; Write-Host "  FAIL  $Name" -ForegroundColor Red }
}

. $script
Add-Type -TypeDefinition $NativeSource -Language CSharp

# --- Sample data ---

function New-Ico {
    param([int]$Size, [byte]$Fill = 1)
    $image = New-Object byte[] 64
    [BitConverter]::GetBytes([int]40).CopyTo($image, 0)
    $image[60] = $Fill
    $d = [byte]($Size % 256)
    [byte[]](@(0, 0, 1, 0, 1, 0, $d, $d, 0, 0, 1, 0, 32, 0, 64, 0, 0, 0, 22, 0, 0, 0) + $image)
}
function Same { param($A, $B) [BitConverter]::ToString([byte[]]$A) -eq [BitConverter]::ToString([byte[]]$B) }
function New-Url {
    param([string]$Name, [string]$Id, [string]$IconFile)
    $path = Join-Path $links "$Name.url"
    [IO.File]::WriteAllText($path, "[InternetShortcut]`r`nURL=steam://rungameid/$Id`r`nIconFile=$IconFile`r`nIconIndex=0`r`n", [Text.Encoding]::Unicode)
    $path
}
function New-AppInfo {
    param([string]$Path, [int]$Version, [hashtable]$Icons)
    $ms = New-Object IO.MemoryStream
    $w = New-Object IO.BinaryWriter $ms
    $names = 'appinfo', 'appid', 'common', 'clienticon', 'icon'
    $z = { param($writer, $s) $writer.Write([Text.Encoding]::UTF8.GetBytes($s)); $writer.Write([byte]0) }
    $w.Write([uint32](0x07564400 + $Version)); $w.Write([uint32]1)
    if ($Version -eq 0x29) { $w.Write([int64]0) }
    foreach ($id in $Icons.Keys) {
        $bs = New-Object IO.MemoryStream
        $b = New-Object IO.BinaryWriter $bs
        $b.Write((New-Object byte[] $(if ($Version -eq 0x27) { 40 } else { 60 })))
        $key = { param($type, $name) $b.Write([byte]$type); if ($Version -eq 0x29) { $b.Write([int][array]::IndexOf($names, $name)) } else { & $z $b $name } }
        & $key 0 'appinfo'; & $key 2 'appid'; $b.Write([int]$id)
        & $key 0 'common'; & $key 1 'icon'; & $z $b 'wrong'; & $key 1 'clienticon'; & $z $b $Icons[$id]
        $b.Write([byte[]](8, 8, 8))
        $body = $bs.ToArray()
        $w.Write([uint32]$id); $w.Write([uint32]$body.Length); $w.Write($body)
    }
    $w.Write([uint32]0)
    if ($Version -eq 0x29) {
        $table = $ms.Position
        $w.Write([int]$names.Count); foreach ($n in $names) { & $z $w $n }
        $ms.Position = 8; $w.Write([int64]$table)
    }
    [IO.File]::WriteAllBytes($Path, $ms.ToArray())
}

try {
    $steam = Join-Path $root 'Steam'
    $games = Join-Path $steam 'steam\games'
    $links = Join-Path $root 'links [1]'          # brackets are wildcards in PowerShell
    $common = Join-Path $steam 'steamapps\common'
    foreach ($d in $games, $links, $common, (Join-Path $steam 'appcache')) { [void][IO.Directory]::CreateDirectory($d) }
    $h = @{}; foreach ($c in 'a', 'b', 'c', 'd', 'e', 'f') { $h[$c] = $c * 40 }

    Write-Host 'Icon files'
    $ico = New-Ico 256
    Check 'size 256' ([IcoMender.Ico]::MaxSize($ico) -eq 256)
    Check 'size 32' ([IcoMender.Ico]::MaxSize((New-Ico 32)) -eq 32)
    Check 'cut off file is broken' ([IcoMender.Ico]::MaxSize([byte[]]$ico[0..60]) -eq 0)
    Check 'empty file is broken' ([IcoMender.Ico]::MaxSize((New-Object byte[] 0)) -eq 0)
    Check 'zeroes are broken' ([IcoMender.Ico]::MaxSize((New-Object byte[] 500)) -eq 0)
    Check 'web page is broken' ([IcoMender.Ico]::MaxSize([Text.Encoding]::ASCII.GetBytes('<html>' * 50)) -eq 0)
    $notepad = [IcoMender.ExeIcon]::Extract("$env:SystemRoot\regedit.exe", 128)
    Check 'icon from a program' ($notepad -and $notepad.MaxSize -ge 32)
    Check 'program without icon' ($null -eq [IcoMender.ExeIcon]::Extract($script, 128))

    Write-Host 'Helper programs are skipped, games are not'
    foreach ($n in 'unins000.exe', 'UnityCrashHandler64.exe', 'EasyAntiCheat_EOS_Setup.exe', 'vcredist_x64.exe', 'CrashReportClient.exe') { Check $n ($n -match $HelperExe) }
    foreach ($n in 'Reach.exe', 'BeachGame.exe', 'Peace.exe', 'Game-Win64-Shipping.exe') { Check $n ($n -notmatch $HelperExe) }

    Write-Host 'Languages'
    foreach ($p in @('ja-JP', 'ja'), @('en-GB', 'en'), @('zh-CN', 'zh-Hans'), @('zh-TW', 'zh-Hant'), @('zh-Hant-HK', 'zh-Hant'), @('pt-BR', 'pt'), @('sv-SE', 'en')) {
        Check "$($p[0]) -> $($p[1])" ((Resolve-Language $p[0]) -eq $p[1])
    }
    foreach ($lang in $Texts.Keys) {
        $bad = @($Texts['en'].Keys | Where-Object {
                $holes = { param($s) (([regex]::Matches("$s", '\{\d\}') | ForEach-Object Value | Sort-Object) -join '') }
                -not $Texts[$lang][$_] -or (& $holes $Texts[$lang][$_]) -ne (& $holes $Texts['en'][$_])
            })
        Check "$lang is complete $bad" ($bad.Count -eq 0 -and $Texts[$lang].Count -eq $Texts['en'].Count)
    }

    Write-Host 'Steam game list'
    foreach ($v in 0x27, 0x28, 0x29) {
        $f = Join-Path $root "appinfo$v.vdf"
        New-AppInfo $f $v @{ 10 = $h.a; 20 = $h.b }
        $icons = [IcoMender.AppInfo]::ReadClientIcons($f)
        Check "format $v" ($icons.Count -eq 2 -and $icons[[uint32]10] -eq $h.a -and $icons[[uint32]20] -eq $h.b)
    }

    Write-Host 'Shortcuts'
    $read = { param($path) Read-Shortcut (Get-Item -LiteralPath $path) }
    $r = & $read (New-Url 'ゲーム 게임 é' '10' "$games\$($h.a).ico")
    Check '.url with a name in any language' ($r.AppId -eq '10' -and $r.Hash -eq $h.a -and $r.Supported)
    Check 'other file in other folder is refused' (-not (& $read (New-Url 't1' '10' "C:\Windows\$($h.a).ico")).Supported)
    Check 'network path is refused' (-not (& $read (New-Url 't2' '10' "\\server\x\steam\games\$($h.a).ico")).Supported)
    Check 'path with .. is refused' (-not (& $read (New-Url 't3' '10' "C:\a\..\steam\games\$($h.a).ico")).Supported)
    Check 'game added by hand is refused' (-not (& $read (New-Url 't4' '13835058055282163712' "$games\$($h.a).ico")).Supported)
    $web = Join-Path $links 'web.url'; [IO.File]::WriteAllText($web, "[InternetShortcut]`r`nURL=https://example.com/`r`n")
    Check 'web link is ignored' ($null -eq (& $read $web))
    $shell = New-Object -ComObject WScript.Shell
    $lnk = $shell.CreateShortcut((Join-Path $root 'app.lnk'))
    $lnk.TargetPath = "$env:SystemRoot\steam.exe"; $lnk.Arguments = '-silent -applaunch 10'; $lnk.IconLocation = "$games\$($h.a).ico,0"; $lnk.Save()
    $uni = Join-Path $links '日本語 한국어.lnk'
    [IO.File]::Move((Join-Path $root 'app.lnk'), $uni)
    $r = & $read $uni
    Check '.lnk with a name in any language' ($r.AppId -eq '10' -and $r.Hash -eq $h.a -and $r.Supported)

    Write-Host 'Repair'
    Get-ChildItem -LiteralPath $links | Remove-Item
    $server = @{ "10/$($h.a)" = (New-Ico 256 10); "20/$($h.b)" = (New-Ico 32 20); "30/$($h.d)" = (New-Ico 256 30); "60/$($h.f)" = (New-Ico 32 60) }
    $asked = New-Object Collections.ArrayList
    function Get-SteamIcon { param($AppId, $Hash) [void]$asked.Add("$AppId/$Hash"); if ($server["$AppId/$Hash"]) { return , ([byte[]]$server["$AppId/$Hash"]) } }
    New-AppInfo (Join-Path $steam 'appcache\appinfo.vdf') 0x29 @{ 30 = $h.d }
    # Game 20 is installed. Its program holds an icon.
    [void][IO.Directory]::CreateDirectory("$common\Twenty\bin")
    Copy-Item "$env:SystemRoot\explorer.exe" "$common\Twenty\bin\Twenty.exe"
    [IO.File]::WriteAllText("$steam\steamapps\appmanifest_20.acf", "`"AppState`"`r`n{`r`n  `"installdir`"  `"Twenty`"`r`n}")
    [void](New-Url 'one' '10' "$games\$($h.a).ico")
    [void](New-Url 'one again' '10' "$games\$($h.a).ico")
    [void](New-Url 'two' '20' "$games\$($h.b).ico")
    [void](New-Url 'three' '30' "$games\$($h.c).ico")
    [void](New-Url 'healthy' '50' "$games\$($h.e).ico")
    [void](New-Url 'small only' '60' "$games\$($h.f).ico")
    [void](New-Url 'gone' '70' "$games\$('7' * 40).ico")
    $healthy = New-Ico 48 99
    [IO.File]::WriteAllBytes("$games\$($h.e).ico", $healthy)
    [IO.File]::WriteAllBytes("$games\$($h.a).ico", (New-Object byte[] 0))
    $before = Get-ChildItem -LiteralPath $links | Get-FileHash | ForEach-Object Hash

    $ShortcutFolder = @($links); $SteamFolder = $steam; $Language = 'en'; $env:LOCALAPPDATA = Join-Path $root 'local'
    $CheckOnly = $true
    Check 'check only: code 10' ((Invoke-IcoMender) -eq 10)
    Check 'check only: nothing written, nothing asked' ((Get-ChildItem -LiteralPath $games).Count -eq 2 -and $asked.Count -eq 0)
    $CheckOnly = $false

    Check 'one icon cannot be found: code 10' ((Invoke-IcoMender) -eq 10)
    $file = { param($c) [IO.File]::ReadAllBytes("$games\$c.ico") }
    Check 'broken file is replaced by the Steam icon' (Same (& $file $h.a) $server["10/$($h.a)"])
    Check 'shared icon is fetched once' (@($asked | Where-Object { $_ -eq "10/$($h.a)" }).Count -eq 1)
    Check 'large icon of the program beats a small Steam icon' ([IcoMender.Ico]::MaxSize((& $file $h.b)) -ge 128)
    Check 'current icon is used if the old one is gone' (Same (& $file $h.c) $server["30/$($h.d)"])
    Check 'small icon is not enlarged' (Same (& $file $h.f) $server["60/$($h.f)"])
    Check 'healthy icon is untouched and not asked for' ((Same (& $file $h.e) $healthy) -and -not ($asked -match '^50/'))
    Check 'nothing is written for an unknown icon' (-not (Test-Path "$games\$('7' * 40).ico"))
    Check 'shortcuts are unchanged' ("$before" -eq "$(Get-ChildItem -LiteralPath $links | Get-FileHash | ForEach-Object Hash)")
    Check 'no temporary files are left' (@(Get-ChildItem -LiteralPath $games -Filter *.tmp).Count -eq 0)

    Remove-Item -LiteralPath (Join-Path $links 'gone.url')
    $asked.Clear()
    Check 'second run: code 0, nothing asked' ((Invoke-IcoMender) -eq 0 -and $asked.Count -eq 0)

    $server["50/$($h.e)"] = New-Ico 256 50
    $All = $true
    Check '-All: code 0' ((Invoke-IcoMender) -eq 0)
    Check '-All renews a healthy icon' (Same (& $file $h.e) $server["50/$($h.e)"])
    $saved = @(Get-ChildItem (Join-Path $root 'local') -Recurse -Filter "$($h.e).ico")
    Check '-All keeps the old icon' ($saved.Count -eq 1 -and (Same ([IO.File]::ReadAllBytes($saved[0].FullName)) $healthy))

    Write-Host 'Files'
    $raw = [IO.File]::ReadAllBytes($script)
    Check 'IcoMender.ps1 starts with a UTF-8 mark (5.1 needs it)' ($raw[0] -eq 0xEF -and $raw[1] -eq 0xBB -and $raw[2] -eq 0xBF)
    $cmd = [IO.File]::ReadAllText((Join-Path $repo 'IcoMender.cmd'))
    Check 'IcoMender.cmd is ASCII with CRLF' ($cmd -notmatch '[^\x00-\x7F]' -and $cmd -notmatch '(?<!\r)\n')
}
finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }

Write-Host ''
Write-Host "PowerShell $($PSVersionTable.PSVersion): $passed passed, $failures failed"
exit [int]($failures -gt 0)
