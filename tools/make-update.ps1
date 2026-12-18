# GtaSub 自动更新包生成脚本
#
# 前提：改好源码里的 Program.Ver 并重新编译出 GtaSub.exe
# 用法：
#   .\tools\make-update.ps1 -Deploy
#   .\tools\make-update.ps1 -Notes "修复…；新增…" -Deploy
#   .\tools\make-update.ps1 -NotesFile 更新说明.txt -Deploy
#
# 产物在 dist\update_<版本>\：
#   GtaSub_<版本>.exe   新版本主程序
#   latest.json         更新清单（版本 / 说明 / 文件 / sha256 / size）
# 加 -Deploy 会把这两个文件拷到本机看图服务的更新目录 E:\QQBot\gallery\gtasub\，
# 客户端通过 https://gallery.439999.asia/gtasub/latest.json 自动拿到（不用口令）。
#
# 可选参数：
#   -Exe        要打包的 exe，默认 ..\GtaSub.exe
#   -Version    手动指定版本号，默认从 GtaSub.cs 的 Program.Ver 读
#   -Rev        同版本小修修订号，默认从 GtaSub.cs 的 Program.Rev 读（0 = 首发，不写修订号）
#   -Notes      更新说明（更新窗口里显示给用户看，建议 3~5 行短句）
#   -NotesFile  从文本文件读更新说明
#   -PageUrl    其他文件（引擎、字幕库等）的下载网址，写进清单的 page 字段，更新窗口里显示成可点链接；
#               传空字符串则不显示。默认指向 GitHub Releases
#   -EngineVer  其他文件（插件引擎）的最新版本号，写进清单的 engine 字段，客户端和本机
#               GameSub\engine-build.txt 对比，有新版本会提示；不填就自动从 engine-build.txt 读
#   -PanUrl     百度网盘下载地址，写进清单 pan 字段（更新窗口显示“网盘下载”链接）；传空字符串则不写
#   -QuarkUrl   夸克网盘下载地址，写进清单 quark 字段（更新窗口显示“夸克网盘下载”链接）；传空字符串则不写
#   -OutDir     输出目录，默认 dist\update_<版本>
#   -DeployDir  部署目录，默认 E:\QQBot\gallery\gtasub
#   -Deploy     是否把产物拷到 DeployDir（不写就只生成不部署）
param(
    [string]$Exe = '',
    [string]$Version = '',
    [int]$Rev = -1,
    [string]$Notes = '',
    [string]$NotesFile = '',
    [string]$PageUrl = 'https://github.com/k1447266100-alt/GtaSub/releases',
    [string]$EngineVer = '',
    [string]$PanUrl = 'https://pan.baidu.com/s/1uiTvqkgPl-2NcUTy-6J3rA?pwd=9qgw',
    [string]$QuarkUrl = 'https://pan.quark.cn/s/0ab25aa886d8',
    [string]$PanCode = '9qgw',
    [string]$QuarkCode = 'S9VB',
    [string]$OutDir = '',
    [string]$DeployDir = 'E:\QQBot\gallery\gtasub',
    [switch]$Deploy
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
if (-not $Exe) { $Exe = Join-Path $root 'GtaSub.exe' }
if (-not (Test-Path -LiteralPath $Exe)) { throw "找不到 exe: $Exe" }

if (-not $Version) {
    $src = Join-Path $root 'GtaSub.cs'
    if (Test-Path -LiteralPath $src) {
        $m = Select-String -LiteralPath $src -Pattern 'const string Ver\s*=\s*"([^"]+)"' | Select-Object -First 1
        if ($m) { $Version = $m.Matches[0].Groups[1].Value }
    }
}
if (-not $Version) { throw '没有版本号：请改源码里的 Program.Ver，或用 -Version 指定' }
if ($Rev -lt 0) {
    $Rev = 0
    $src2 = Join-Path $root 'GtaSub.cs'
    if (Test-Path -LiteralPath $src2) {
        $mr = Select-String -LiteralPath $src2 -Pattern 'const int Rev\s*=\s*(\d+)' | Select-Object -First 1
        if ($mr) { $Rev = [int]$mr.Matches[0].Groups[1].Value }
    }
}

if ($NotesFile) { $Notes = [IO.File]::ReadAllText($NotesFile, [Text.Encoding]::UTF8) }
if ($null -eq $Notes) { $Notes = '' }
$Notes = $Notes.Trim()

if (-not $OutDir) { $OutDir = Join-Path $root ("dist\update_" + $Version) }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

# 插件引擎版本：优先 -EngineVer；否则按根目录 GtaSub.ini 的 config/app 路径（或 GameSub）找 engine-build.txt
$EngineVer = ($EngineVer + '').Trim()
if (-not $EngineVer) {
    $cands = New-Object System.Collections.Generic.List[string]
    $iniPath = Join-Path $root 'GtaSub.ini'
    if (Test-Path -LiteralPath $iniPath) {
        foreach ($line in (Get-Content -LiteralPath $iniPath -Encoding UTF8)) {
            if ($line -match '^\s*(config|app)\s*=\s*(.+?)\s*$') {
                $p = $Matches[2].Trim('"')
                $d = Split-Path $p -Parent
                if ($d) { $cands.Add($d) }
            }
        }
    }
    $cands.Add((Join-Path $root 'GameSub'))
    foreach ($d in $cands) {
        $bf = Join-Path $d 'engine-build.txt'
        if (Test-Path -LiteralPath $bf) {
            $first = Get-Content -LiteralPath $bf -Encoding UTF8 | Where-Object { $_.Trim() } | Select-Object -First 1
            if ($first -match '(\d+(?:\.\d+)+)\s*build\s*(\d+)') {
                $EngineVer = $Matches[1] + ' build ' + $Matches[2]
                break
            }
        }
    }
}

$name = "GtaSub_$Version.exe"
$dest = Join-Path $OutDir $name
Copy-Item -LiteralPath $Exe -Destination $dest -Force
$f = Get-Item -LiteralPath $dest
$sha = (Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash.ToLowerInvariant()

if ($null -eq $PageUrl) { $PageUrl = '' }
$PageUrl = $PageUrl.Trim()
if ($null -eq $PanUrl) { $PanUrl = '' }
$PanUrl = $PanUrl.Trim()
if ($null -eq $QuarkUrl) { $QuarkUrl = '' }
$QuarkUrl = $QuarkUrl.Trim()
if ($null -eq $PanCode) { $PanCode = '' }
$PanCode = $PanCode.Trim()
if ($null -eq $QuarkCode) { $QuarkCode = '' }
$QuarkCode = $QuarkCode.Trim()

$doc = [ordered]@{
    version = $Version
    notes   = $Notes
    url     = $name
    sha256  = $sha
    size    = $f.Length
    date    = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
}
if ($PageUrl) { $doc['page'] = $PageUrl }
if ($PanUrl) { $doc['pan'] = $PanUrl }
if ($QuarkUrl) { $doc['quark'] = $QuarkUrl }
if ($PanCode) { $doc['pan_code'] = $PanCode }
if ($QuarkCode) { $doc['quark_code'] = $QuarkCode }
if ($EngineVer) { $doc['engine'] = $EngineVer }
    if ($Rev -gt 0) { $doc['rev'] = $Rev }
$json = $doc | ConvertTo-Json -Depth 4
$manifest = Join-Path $OutDir 'latest.json'
[IO.File]::WriteAllText($manifest, $json, (New-Object Text.UTF8Encoding($false)))

Write-Host ("已生成自动更新包：{0}" -f $OutDir)
Write-Host ("  版本    : {0}{1}" -f $Version, $(if ($Rev -gt 0) { "（修订 $Rev）" } else { '' }))
Write-Host ("  主程序  : {0}  ({1} 字节)" -f $name, $f.Length)
Write-Host ("  sha256  : {0}" -f $sha)
Write-Host ("  引擎    : {0}" -f $(if ($EngineVer) { $EngineVer } else { '（没找到 engine-build.txt，清单不写 engine）' }))
Write-Host ("  说明    : {0} 行" -f (($Notes -split "`r?`n").Count))

if ($Deploy) {
    if (-not $DeployDir) { throw '没填 DeployDir' }
    if (-not (Test-Path -LiteralPath $DeployDir)) { New-Item -ItemType Directory -Force -Path $DeployDir | Out-Null }
    Copy-Item -LiteralPath $dest -Destination (Join-Path $DeployDir $name) -Force
    Copy-Item -LiteralPath $manifest -Destination (Join-Path $DeployDir 'latest.json') -Force
    Write-Host ""
    Write-Host ("已部署到 {0}" -f $DeployDir)
    Write-Host "客户端更新地址（内置默认）：https://gallery.439999.asia/gtasub/latest.json"
} else {
    Write-Host ""
    Write-Host "还没部署：加 -Deploy 直接拷到 E:\QQBot\gallery\gtasub\，"
    Write-Host "或手动把 GtaSub_<版本>.exe 和 latest.json 传上去。"
    Write-Host "客户端更新地址（内置默认）：https://gallery.439999.asia/gtasub/latest.json"
}