param(
  [string]$GameDir = "",
  [switch]$Uninstall
)

$ErrorActionPreference = "Stop"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Find-GameDir {
  param([string]$Hint)
  if ($Hint -and (Test-Path (Join-Path $Hint "resources\app.asar"))) {
    return (Resolve-Path $Hint).Path
  }

  $steamRoots = New-Object System.Collections.Generic.List[string]
  try {
    $reg = Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue
    if ($reg -and $reg.SteamPath) { $steamRoots.Add(($reg.SteamPath -replace '/', '\')) }
  } catch {}
  foreach ($p in @("C:\Program Files (x86)\Steam", "C:\Program Files\Steam", "D:\Steam", "E:\Steam", "F:\Steam", "D:\SteamLibrary", "E:\SteamLibrary")) {
    if ((Test-Path $p) -and -not $steamRoots.Contains($p)) { $steamRoots.Add($p) }
  }

  $libs = New-Object System.Collections.Generic.List[string]
  foreach ($root in $steamRoots) {
    if (-not $libs.Contains($root)) { $libs.Add($root) }
    $vdf = Join-Path $root "steamapps\libraryfolders.vdf"
    if (Test-Path $vdf) {
      foreach ($line in (Get-Content $vdf -ErrorAction SilentlyContinue)) {
        if ($line -match '"path"\s+"([^"]+)"') {
          $lp = $matches[1] -replace '\\\\', '\'
          if ((Test-Path $lp) -and -not $libs.Contains($lp)) { $libs.Add($lp) }
        }
      }
    }
  }

  foreach ($lib in $libs) {
    $cand = Join-Path $lib "steamapps\common\SEND MORE MEN"
    if (Test-Path (Join-Path $cand "resources\app.asar")) { return $cand }
  }
  return $null
}

function ConvertFrom-JsonToDict {
  param($Obj)
  if ($Obj -is [System.Management.Automation.PSCustomObject]) {
    $dict = New-Object 'System.Collections.Generic.Dictionary[string,object]'
    foreach ($p in $Obj.PSObject.Properties) {
      $dict[$p.Name] = ConvertFrom-JsonToDict $p.Value
    }
    return ,$dict
  }
  return $Obj
}

function Get-AsarIntegrity {
  param([byte[]]$Bytes)
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $blockSize = 4194304
    $fullHash = ($sha.ComputeHash($Bytes) | ForEach-Object { $_.ToString("x2") }) -join ""
    $blocks = New-Object System.Collections.Generic.List[string]
    if ($Bytes.Length -eq 0) {
      $blocks.Add($fullHash)
    } else {
      for ($off = 0; $off -lt $Bytes.Length; $off += $blockSize) {
        $len = [Math]::Min($blockSize, $Bytes.Length - $off)
        $bHash = ($sha.ComputeHash($Bytes, $off, $len) | ForEach-Object { $_.ToString("x2") }) -join ""
        $blocks.Add($bHash)
      }
    }
    $res = New-Object 'System.Collections.Generic.Dictionary[string,object]'
    $res["algorithm"] = "SHA256"
    $res["hash"] = $fullHash
    $res["blockSize"] = $blockSize
    $res["blocks"] = $blocks.ToArray()
    return ,$res
  } finally {
    $sha.Dispose()
  }
}

function Find-LastZhAssignEnd {
  param([string]$Html)
  $ms = [regex]::Matches($Html, 'Object\.assign\(([a-zA-Z0-9_$]+)\.zh,\{')
  if ($ms.Count -eq 0) { throw "Could not find Object.assign(<var>.zh,{...}) in app/index.html (game structure changed)." }
  $last = $ms[$ms.Count - 1]
  $script:zhVar = $last.Groups[1].Value
  $i = $last.Index + $last.Length - 1
  $depth = 0
  $inStr = $null
  $esc = $false
  for (; $i -lt $Html.Length; $i++) {
    $ch = $Html[$i]
    if ($null -ne $inStr) {
      if ($esc) { $esc = $false }
      elseif ($ch -eq '\') { $esc = $true }
      elseif ($ch -eq $inStr) { $inStr = $null }
    } else {
      if ($ch -eq '"' -or $ch -eq "'" -or $ch -eq '`') { $inStr = $ch }
      elseif ($ch -eq '{') { $depth++ }
      elseif ($ch -eq '}') {
        $depth--
        if ($depth -eq 0) { $i++; break }
      }
    }
  }
  while ($i -lt $Html.Length -and ($Html[$i] -eq ')' -or $Html[$i] -eq ';')) {
    $c = $Html[$i]
    $i++
    if ($c -eq ';') { break }
  }
  return $i
}

function Patch-IndexHtml {
  param([string]$Html, [string]$PatchSnippet, [bool]$RemoveOnly)
  $startTag = "/*SMM_ZH_FIX_START*/"
  $endTag = "/*SMM_ZH_FIX_END*/"
  $s = $Html.IndexOf($startTag)
  if ($s -ge 0) {
    $e = $Html.IndexOf($endTag, $s)
    if ($e -gt $s) {
      $Html = $Html.Remove($s, ($e + $endTag.Length) - $s)
    }
  }
  # Optional VS-banner & WATCH-button translation fixes (reversible & update-safe)
  $vsPatched = '/*SMM_ZH_VS_P*/'
  $watchPatched = '/*SMM_ZH_W_P*/'
  if ($RemoveOnly) {
    $Html = [regex]::Replace($Html, '\/\*SMM_ZH_VS_P\*\/\(([a-zA-Z0-9_$]+)\.custom\?\1\.short:[a-zA-Z0-9_$]+\(\1\.short\)\)', '$1.short')
    $Html = [regex]::Replace($Html, '\/\*SMM_ZH_VS_P\*\/[a-zA-Z0-9_$]+\(([a-zA-Z0-9_$]+)\)', '$1.short')
    $Html = [regex]::Replace($Html, '\/\*SMM_ZH_W_P\*\/[a-zA-Z0-9_$]+\(([a-zA-Z0-9_$]+\[[01]\]\.name)\)', '$1')
    return $Html
  }
  $insertAt = Find-LastZhAssignEnd -Html $Html
  $dynSnippet = $PatchSnippet.Replace('__SMM_ZH_VAR__', $script:zhVar)
  Write-Host "[OK] Auto-detected localization dictionary object: $($script:zhVar).zh" -ForegroundColor Green
  $Html = $Html.Insert($insertAt, $dynSnippet)

  # Auto-detect the minified translation function (N in v1.12.11, I in v1.12.16, etc.)
  $tFnMatch = [regex]::Match($Html, 'function ([a-zA-Z0-9_$]+)\(e,t\)\{"string"!=typeof e&&\(e=null==e\?"":String\(e\)\)')
  $tFn = if ($tFnMatch.Success) { $tFnMatch.Groups[1].Value } else { $null }

  # 1) Fix 2-army battle intro banner: A.short VS a.short -> localized short names (minifier-proof)
  if ($tFn -and -not $Html.Contains($vsPatched)) {
    $escT = [regex]::Escape($tFn)
    $vsRe = '([a-zA-Z0-9_$]+)\(([a-zA-Z0-9_$]+),([a-zA-Z0-9_$]+)\.short,([a-zA-Z0-9_$]+)\/2-7\*([a-zA-Z0-9_$]+),([a-zA-Z0-9_$]+),\5,\3\.hud,"r","#000"\),\1\(\2,' + $escT + '\("VS"\),\4\/2,\6,\5,"#e8e0c8","c","#000"\),\1\(\2,([a-zA-Z0-9_$]+)\.short,\4\/2\+7\*\5,\6,\5,\7\.hud,"l","#000"\)'
    $vsRep = '$1($2,/*SMM_ZH_VS_P*/($3.custom?$3.short:' + $tFn + '($3.short)),$4/2-7*$5,$6,$5,$3.hud,"r","#000"),$1($2,' + $tFn + '("VS"),$4/2,$6,$5,"#e8e0c8","c","#000"),$1($2,/*SMM_ZH_VS_P*/($7.custom?$7.short:' + $tFn + '($7.short)),$4/2+7*$5,$6,$5,$7.hud,"l","#000")'
    $next = [regex]::Replace($Html, $vsRe, $vsRep)
    if ($next -ne $Html) {
      Write-Host "[OK] Enabled localized VS battle intro banner (fn=$tFn)." -ForegroundColor Green
      $Html = $next
    } else {
      Write-Host "[INFO] VS battle intro banner already changed/fixed; skipped safely." -ForegroundColor Yellow
    }
  }

  # 2) Fix WATCH button in menu: esc(arr[0].name) VS esc(arr[1].name) -> translate names (minifier-proof)
  if ($tFn -and -not $Html.Contains($watchPatched)) {
    $escT = [regex]::Escape($tFn)
    $wRe = '([a-zA-Z0-9_$]+)\(([a-zA-Z0-9_$]+)\[0\]\.name\)\}\s*<i>\$\{' + $escT + '\("VS"\)\}<\/i>\s*\$\{\1\(\2\[1\]\.name\)'
    $wRep = '$1(/*SMM_ZH_W_P*/' + $tFn + '($2[0].name))} <i>${' + $tFn + '("VS")}</i> ${$1(/*SMM_ZH_W_P*/' + $tFn + '($2[1].name))'
    $nextW = [regex]::Replace($Html, $wRe, $wRep)
    if ($nextW -ne $Html) {
      Write-Host "[OK] Enabled localized WATCH matchup label (fn=$tFn)." -ForegroundColor Green
      $Html = $nextW
    }
  }
  return $Html
}

$resolvedGame = Find-GameDir -Hint $GameDir
if (-not $resolvedGame) {
  $inputDir = Read-Host "Could not auto-detect SEND MORE MEN. Paste full game folder path"
  $resolvedGame = Find-GameDir -Hint $inputDir.Trim('"')
}
if (-not $resolvedGame) {
  Write-Host "[ERROR] Could not find resources\app.asar in the specified folder." -ForegroundColor Red
  exit 1
}

$targetExe = Join-Path $resolvedGame "SendMoreMen.exe"
$running = Get-Process -Name "SendMoreMen" -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $targetExe }
if ($running) {
  Write-Host "[ERROR] SendMoreMen.exe is currently running! Please close the game first." -ForegroundColor Red
  exit 1
}

$resDir = Join-Path $resolvedGame "resources"
$asarPath = Join-Path $resDir "app.asar"
$bakPath = Join-Path $resDir "app.asar.before-zh-fix.bak"
$repoRoot = Split-Path -Parent $PSScriptRoot
$fixesPath = Join-Path $repoRoot "fixes_zh_CN.json"

$patchSnippet = ""
$fixCount = 0
if (-not $Uninstall) {
  if (-not (Test-Path $fixesPath)) {
    throw "Missing fixes_zh_CN.json at $fixesPath"
  }
  $fixesData = [IO.File]::ReadAllText($fixesPath, $utf8NoBom) | ConvertFrom-Json
  $entries = New-Object 'System.Collections.Generic.List[object[]]'
  foreach ($f in $fixesData.fixes) {
    $oldVal = if ($null -eq $f.old) { $null } else { [string]$f.old }
    $entries.Add(@([string]$f.key, $oldVal, [string]$f.new))
  }
  $fixCount = $entries.Count
  $jsonEntries = ConvertTo-Json -InputObject $entries.ToArray() -Compress -Depth 4
  $patchSnippet = "/*SMM_ZH_FIX_START*/try{if(typeof __SMM_ZH_VAR__==='object'&&__SMM_ZH_VAR__&&__SMM_ZH_VAR__.zh){for(const [k,o,n] of $jsonEntries){if(o===null?!(k in __SMM_ZH_VAR__.zh):__SMM_ZH_VAR__.zh[k]===o)__SMM_ZH_VAR__.zh[k]=n;}}}catch(_){}/*SMM_ZH_FIX_END*/"
  if (-not (Test-Path $bakPath)) {
    Copy-Item $asarPath $bakPath -Force
    Write-Host "[OK] Saved backup: app.asar.before-zh-fix.bak" -ForegroundColor Green
  }
}

Write-Host "Game folder: $resolvedGame" -ForegroundColor Cyan
Write-Host ($(if ($Uninstall) { "Removing Chinese Localization Fix..." } else { "Applying $fixCount Simplified Chinese localization fixes..." })) -ForegroundColor Cyan

$tmpAsar = Join-Path $resDir "app.asar.zhfix.tmp"
$fsIn = [System.IO.File]::OpenRead($asarPath)
try {
  $br = New-Object System.IO.BinaryReader($fsIn)
  [void]$br.ReadUInt32()
  $headerBufLen = $br.ReadUInt32()
  [void]$br.ReadUInt32()
  $jsonLen = $br.ReadUInt32()
  $jsonStr = $utf8NoBom.GetString($br.ReadBytes($jsonLen))
  $header = ConvertFrom-JsonToDict ($jsonStr | ConvertFrom-Json)
  $dataOffset = [int64](8 + $headerBufLen)

  $chunks = New-Object 'System.Collections.Generic.List[byte[]]'
  $script:curOffset = [int64]0

  function Rebuild-Node {
    param($Node, [string]$RelPath)
    $outFiles = New-Object 'System.Collections.Generic.Dictionary[string,object]'
    foreach ($key in $Node["files"].Keys) {
      $entry = $Node["files"][$key]
      $childRel = if ($RelPath) { "$RelPath/$key" } else { $key }
      if ($entry.ContainsKey("files")) {
        $outFiles[$key] = Rebuild-Node -Node $entry -RelPath $childRel
      } elseif ($entry.ContainsKey("unpacked") -and $entry["unpacked"]) {
        $outFiles[$key] = $entry
      } else {
        $fsIn.Position = $dataOffset + [int64]$entry["offset"]
        $raw = $br.ReadBytes([int]$entry["size"])
        if ($childRel -eq "app/index.html") {
          $html = $utf8NoBom.GetString($raw)
          $patched = Patch-IndexHtml -Html $html -PatchSnippet $patchSnippet -RemoveOnly ([bool]$Uninstall)
          $raw = $utf8NoBom.GetBytes($patched)
          $integ = Get-AsarIntegrity -Bytes $raw
        } else {
          $integ = $entry["integrity"]
        }
        $chunks.Add($raw)
        $newEntry = New-Object 'System.Collections.Generic.Dictionary[string,object]'
        $newEntry["size"] = $raw.Length
        $newEntry["offset"] = [string]$script:curOffset
        $newEntry["integrity"] = $integ
        $outFiles[$key] = $newEntry
        $script:curOffset += $raw.Length
      }
    }
    $res = New-Object 'System.Collections.Generic.Dictionary[string,object]'
    $res["files"] = $outFiles
    return ,$res
  }

  $newHeader = Rebuild-Node -Node $header -RelPath ""
  $newJsonBytes = $utf8NoBom.GetBytes((ConvertTo-Json -InputObject $newHeader -Depth 100 -Compress))
  $jLen = $newJsonBytes.Length
  $paddedLen = ($jLen + 3) -band (-bnot 3)
  $padCount = $paddedLen - $jLen

  $fsOut = [System.IO.File]::Create($tmpAsar)
  try {
    $bw = New-Object System.IO.BinaryWriter($fsOut)
    $bw.Write([uint32]4)
    $bw.Write([uint32](4 + 4 + $paddedLen))
    $bw.Write([uint32](4 + $paddedLen))
    $bw.Write([uint32]$jLen)
    $bw.Write($newJsonBytes)
    if ($padCount -gt 0) { $bw.Write((New-Object byte[] $padCount)) }
    foreach ($c in $chunks) { $bw.Write($c) }
    $bw.Flush()
  } finally {
    $fsOut.Dispose()
  }
} finally {
  $fsIn.Dispose()
}

Move-Item $tmpAsar $asarPath -Force
if ($Uninstall) {
  Write-Host "[OK] Removed Chinese Localization Fix from app.asar (other mods preserved)." -ForegroundColor Green
} else {
  Write-Host "[OK] Installed Chinese Localization Fix ($fixCount fixes) into app.asar!" -ForegroundColor Green
  Write-Host "Launch SEND MORE MEN from Steam and select Simplified Chinese." -ForegroundColor Cyan
}
