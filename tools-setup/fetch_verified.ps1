# fetch_verified.ps1 - download files listed in a manifest and verify SHA-256.
# Manifest: tab-separated lines "url<TAB>filename<TAB>sha256" (sha256 may be "-" when
# upstream publishes none; then the computed hash is only recorded, and flagged UNVERIFIED).
# Stops at the first failure (download error or hash mismatch). Never overwrites a file
# that already exists with a correct hash; re-downloads one whose hash is wrong only after
# moving it aside, so nothing is silently lost.
param(
    [Parameter(Mandatory = $true)][string]$Manifest,
    [Parameter(Mandatory = $true)][string]$OutDir,
    [Parameter(Mandatory = $true)][string]$Log
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
New-Item -ItemType Directory -Force $OutDir | Out-Null

$lines = Get-Content -LiteralPath $Manifest | Where-Object { $_.Trim() -and -not $_.StartsWith('#') }
foreach ($line in $lines) {
    $parts = $line -split "`t"
    if ($parts.Count -ne 3) { throw "Bad manifest line (need 3 tab-separated fields): $line" }
    $url = $parts[0]; $name = $parts[1]; $want = $parts[2].ToLower()
    $dest = Join-Path $OutDir $name

    if (Test-Path -LiteralPath $dest) {
        $have = (Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash.ToLower()
        if ($want -ne '-' -and $have -eq $want) {
            "$(Get-Date -Format s)`tALREADY-OK`t$name`t$have" | Out-File -Append -Encoding utf8 $Log
            continue
        }
        $aside = "$dest.bad-$(Get-Date -Format yyyyMMddHHmmss)"
        Move-Item -LiteralPath $dest -Destination $aside
        "$(Get-Date -Format s)`tMOVED-ASIDE`t$name`t$aside" | Out-File -Append -Encoding utf8 $Log
    }

    $tmp = "$dest.part"
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $tmp -UserAgent 're1-setup' -TimeoutSec 1800
    } catch {
        "$(Get-Date -Format s)`tDOWNLOAD-FAILED`t$name`t$($_.Exception.Message)" | Out-File -Append -Encoding utf8 $Log
        throw "Download failed for $name : $($_.Exception.Message)"
    }
    $got = (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash.ToLower()
    $size = (Get-Item -LiteralPath $tmp).Length
    if ($want -ne '-' -and $got -ne $want) {
        "$(Get-Date -Format s)`tHASH-MISMATCH`t$name`twant $want got $got size $size" | Out-File -Append -Encoding utf8 $Log
        throw "SHA-256 mismatch for $name : expected $want, got $got (left as $tmp)"
    }
    Move-Item -LiteralPath $tmp -Destination $dest
    $status = if ($want -eq '-') { 'OK-UNVERIFIED' } else { 'OK-VERIFIED' }
    "$(Get-Date -Format s)`t$status`t$name`t$got`t$size`t$url" | Out-File -Append -Encoding utf8 $Log
}
"$(Get-Date -Format s)`tDONE`t$Manifest" | Out-File -Append -Encoding utf8 $Log
