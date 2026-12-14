# Loads Synthea CSVs into the raw schema of medical_portfolio.
# Each CSV becomes a table whose columns are the lowercased headers, all TEXT.
$ErrorActionPreference = 'Stop'
$csvDir = Join-Path $PSScriptRoot '..\synthea\output\csv'
$sqlFile = Join-Path $PSScriptRoot '01_load_raw.generated.sql'
$psql = 'D:\SQL\bin\psql.exe'
if (-not $env:PGPASSWORD) { throw 'Set the PGPASSWORD environment variable before running this script.' }

$lines = @(
  'CREATE SCHEMA IF NOT EXISTS raw;'
)
foreach ($f in Get-ChildItem $csvDir -Filter *.csv | Sort-Object Name) {
  $name = [IO.Path]::GetFileNameWithoutExtension($f.Name)
  $cols = (Get-Content $f.FullName -TotalCount 1).Split(',') |
    ForEach-Object { $_.Trim().ToLower() } |
    Where-Object { $_ -ne '' } |
    ForEach-Object { '"' + $_ + '" text' }
  $path = $f.FullName -replace '\\', '/'
  $lines += "DROP TABLE IF EXISTS raw.$name CASCADE;"
  $lines += "CREATE TABLE raw.$name (" + ($cols -join ', ') + ');'
  $lines += "\copy raw.$name FROM '$path' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')"
  $lines += "ANALYZE raw.$name;"
}
$lines | Set-Content $sqlFile -Encoding utf8
& $psql -U postgres -h localhost -d medical_portfolio -v ON_ERROR_STOP=1 -f $sqlFile
