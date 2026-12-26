# Open GNU Radio Companion with the given .grc files (default: fm_rds_tx.grc)
param([string[]]$Files)
$root = "C:\ProgramData\radioconda"
# Same PATH as an activated conda env; without Library\bin GTK (gio-2.0-0.dll) fails to load
$env:PATH = @("$root", "$root\Library\mingw-w64\bin", "$root\Library\usr\bin",
              "$root\Library\bin", "$root\Scripts", $env:PATH) -join ";"
$env:CONDA_PREFIX = $root
if (-not $Files) { $Files = @((Join-Path $PSScriptRoot "fm_rds_tx.grc")) }
Start-Process -FilePath "$root\Scripts\gnuradio-companion.exe" -ArgumentList ($Files | ForEach-Object { "`"$_`"" })
