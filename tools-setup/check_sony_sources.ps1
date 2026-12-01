# check_sony_sources.ps1 - read-only GitHub API check of licences and status for Sony library sources.
$h = @{ 'User-Agent' = 're1-setup' }
foreach ($r in @('lab313ru/psx_psyq_signatures', 'lab313ru/ghidra_psx_ldr', 'Xeeynamo/sotn-decomp', 'Xeeynamo/psy-z', 'Xeeynamo/psyz', 'mkst/psyq-obj-parser')) {
    try {
        $j = Invoke-RestMethod -Headers $h -Uri "https://api.github.com/repos/$r"
        $lic = if ($j.license) { $j.license.spdx_id } else { 'NONE' }
        "== $r | licence $lic | pushed $([string]$j.pushed_at) | stars $($j.stargazers_count)"
        "   $($j.description)"
    } catch { "== $r : $($_.Exception.Message)" }
}
try {
    $s = Invoke-RestMethod -Headers $h -Uri ("https://api.github.com/search/repositories?per_page=10&q=" + [uri]::EscapeDataString('psyq decomp'))
    "== search 'psyq decomp': $($s.total_count)"
    foreach ($i in $s.items) { $l = if ($i.license) { $i.license.spdx_id } else { 'NONE' }; "   $($i.full_name) | $l | $($i.description)" }
} catch { "search error $($_.Exception.Message)" }
