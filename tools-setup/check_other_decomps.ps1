# check_other_decomps.ps1 - read-only GitHub API check of existing decomps for the roadmap games.
$ErrorActionPreference = 'Continue'
$h = @{ 'User-Agent' = 're1-setup' }
$repos = @('MeganGrass/bio2-ds', 'MeganGrass/bio2-proto', 'anzaldoivan/dino-crisis-2-decomp', 'ecruells/resident-evil-pc-decomp')
foreach ($r in $repos) {
    try {
        $j = Invoke-RestMethod -Headers $h -Uri "https://api.github.com/repos/$r"
        $lic = if ($j.license) { $j.license.spdx_id } else { 'NONE' }
        "== $r | created $($j.created_at) | pushed $($j.pushed_at) | stars $($j.stargazers_count) | license $lic"
        "   desc: $($j.description)"
    } catch { "== $r ERROR $($_.Exception.Message)" }
}
$queries = @('resident evil 3 decomp', 'nemesis decomp', 'bio3 decomp', 'dino crisis decomp', 'resident evil 2 decomp', 'biohazard decomp', 'resident evil decompilation')
foreach ($q in $queries) {
    try {
        $s = Invoke-RestMethod -Headers $h -Uri ("https://api.github.com/search/repositories?per_page=8&q=" + [uri]::EscapeDataString($q))
        "== search '$q': $($s.total_count) results"
        foreach ($i in $s.items) { "   $($i.full_name) | pushed $([string]$i.pushed_at) | $($i.description)" }
    } catch { "== search '$q' ERROR $($_.Exception.Message)" }
}
