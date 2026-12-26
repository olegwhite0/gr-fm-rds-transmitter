# Compile + run an FM+RDS TX flowgraph (soapy_hackrf_sink) on HackRF One.
#   run_tx.ps1 [file.grc]   # default: fm_rds_tx.grc
#
# ⚠️  TRANSMITS on the HackRF. Requires explicit user consent, legal basis and
#     a safe antenna load (see AGENTS.md). Use open_grc.ps1 + GRC "Run" for the
#     GUI route; this is the headless/CLI route (grcc -> python).
$root = "C:\ProgramData\radioconda"
# Same PATH as an activated conda env; without Library\bin GTK (gio-2.0-0.dll) fails to load
$env:PATH = @("$root", "$root\Library\mingw-w64\bin", "$root\Library\usr\bin",
              "$root\Library\bin", "$root\Scripts", $env:PATH) -join ";"
$env:CONDA_PREFIX = $root

$grc = Join-Path $PSScriptRoot "fm_rds_tx.grc"
if ($Args -and $Args.Count -gt 0) {
    $grc = $Args[0]
    if (-not (Test-Path $grc)) { $grc = Join-Path $PSScriptRoot $Args[0] }
}
$base = [System.IO.Path]::GetFileNameWithoutExtension $grc
$out = Join-Path $PSScriptRoot "out"
New-Item -ItemType Directory -Force $out | Out-Null

& "$root\Scripts\grcc.exe" -o $out $grc
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& "$root\python.exe" (Join-Path $out ($base + ".py"))
exit $LASTEXITCODE
