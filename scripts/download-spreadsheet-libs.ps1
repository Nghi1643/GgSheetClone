# Download jsuites and jspreadsheet assets into wwwroot/lib for offline/local use
# Usage: Open PowerShell in the solution folder (where this script is) and run:
#  .\scripts\download-spreadsheet-libs.ps1

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$root = Join-Path $PSScriptRoot '..\wwwroot\lib'
$items = @(
	@{ Urls = @(
			'https://cdn.jsdelivr.net/npm/jsuites@4.9.10/dist/jsuites.css'
		); Dir = 'jsuites'; File = 'jsuites.css' },
	@{ Urls = @(
			'https://cdn.jsdelivr.net/npm/jsuites@4.9.10/dist/jsuites.js'
		); Dir = 'jsuites'; File = 'jsuites.js' },
	@{ Urls = @(
			'https://cdn.jsdelivr.net/npm/jspreadsheet-ce@4.11.1/dist/jspreadsheet.css',
			'https://cdn.jsdelivr.net/npm/jspreadsheet-ce/dist/jspreadsheet.css',
			'https://cdn.jsdelivr.net/npm/jspreadsheet@4.6.1/dist/jspreadsheet.css',
			'https://unpkg.com/jspreadsheet-ce@4.11.1/dist/jspreadsheet.css'
		); Dir = 'jspreadsheet'; File = 'jspreadsheet.css' },
	@{ Urls = @(
			'https://cdn.jsdelivr.net/npm/jspreadsheet-ce@4.11.1/dist/jspreadsheet.js',
			'https://cdn.jsdelivr.net/npm/jspreadsheet-ce/dist/jspreadsheet.js',
			'https://cdn.jsdelivr.net/npm/jspreadsheet@4.6.1/dist/jspreadsheet.js',
			'https://unpkg.com/jspreadsheet-ce@4.11.1/dist/jspreadsheet.js',
			'https://cdn.jsdelivr.net/npm/jexcel@4.6.0/dist/jexcel.js'
		); Dir = 'jspreadsheet'; File = 'jspreadsheet.js' }
)

if (-not (Test-Path $root)) {
	New-Item -Path $root -ItemType Directory -Force | Out-Null
}

$errors = @()
foreach ($it in $items) {
	$dir = Join-Path $root $($it.Dir)
	if (-not (Test-Path $dir)) { New-Item -Path $dir -ItemType Directory -Force | Out-Null }
	$out = Join-Path $dir $($it.File)

	$success = $false
	foreach ($u in $it.Urls) {
		Write-Host "Trying $u -> $out ..."
		try {
			Invoke-WebRequest -Uri $u -OutFile $out -UseBasicParsing -ErrorAction Stop
			Write-Host "  OK"
			$success = $true
			break
		}
		catch {
			Write-Host "  FAILED: $($_.Exception.Message)" -ForegroundColor Yellow
			# continue to next url
		}
	}
	if (-not $success) {
		$errors += @{ Url = ($it.Urls -join ", "); Message = "All attempts failed" }
	}
}

if ($errors.Count -gt 0) {
	Write-Host "\nSome files failed to download:" -ForegroundColor Red
	foreach ($e in $errors) { Write-Host " - $($e.Url): $($e.Message)" }
	Write-Host "\nIf your environment blocks CDN access, download the files manually and place them under $root\jsuites and $root\jspreadsheet as described in wwwroot/lib/README.txt" -ForegroundColor Yellow
	exit 1
}

Write-Host "\nAll files downloaded successfully into $root" -ForegroundColor Green
exit 0
