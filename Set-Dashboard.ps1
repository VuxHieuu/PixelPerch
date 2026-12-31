<#
.SYNOPSIS
Updates the portable Plus dashboard locally using values from a source you may use.
No network access, no credentials, no telemetry. Blank metric values remain unavailable.
#>
[CmdletBinding()]
param(
    [string]$UpdatedAt,
    [string]$OrderedRevenue,
    [string]$CompletedRevenue,
    [string]$OrderCount,
    [string]$Roas
)

$ErrorActionPreference = 'Stop'
$interactive = $PSBoundParameters.Count -eq 0
$template = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'dashboard.example.json') -Raw -Encoding UTF8 | ConvertFrom-Json
if ($template.metrics.Count -ne 4) { throw 'Invalid dashboard template.' }

if ($interactive) {
    Write-Host 'Use only data from sources you are authorized to access. Leave missing metrics blank.'
    $UpdatedAt = Read-Host 'Source timestamp (example 2026-12-31T09:00:00+07:00)'
    $OrderedRevenue = Read-Host $template.metrics[0].label
    $CompletedRevenue = Read-Host $template.metrics[1].label
    $OrderCount = Read-Host $template.metrics[2].label
    $Roas = Read-Host $template.metrics[3].label
}

# Require the source's actual timestamp, not the time this script runs.
$parsed = [DateTimeOffset]::MinValue
if ($UpdatedAt -notmatch '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,7})?(Z|[+-]\d{2}:\d{2})$' -or
    -not [DateTimeOffset]::TryParse($UpdatedAt, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref]$parsed)) {
    throw 'Enter an RFC3339 source timestamp with UTC or an explicit time-zone offset.'
}

function Convert-MetricValue([string]$Value) {
    if ([string]::IsNullOrWhiteSpace($Value)) { return $null }
    $Value = $Value.Trim()
    if ($Value.Length -gt 48 -or $Value -match '\p{Cc}') { throw 'A metric is too long or contains control characters.' }
    return $Value
}

$values = @($OrderedRevenue, $CompletedRevenue, $OrderCount, $Roas)
for ($i = 0; $i -lt 4; $i++) {
    $template.metrics[$i].value = Convert-MetricValue $values[$i]
}
$template.updated_at = $parsed.ToString("yyyy-MM-dd'T'HH:mm:sszzz", [Globalization.CultureInfo]::InvariantCulture)
$json = $template | ConvertTo-Json -Depth 5
$utf8 = [System.Text.UTF8Encoding]::new($false)
if ($utf8.GetByteCount($json) -gt 16384) { throw 'Dashboard is too large.' }

# Keep the previous complete file intact when an input is invalid or writing fails.
$data = Join-Path $PSScriptRoot 'data'
[void][IO.Directory]::CreateDirectory($data)
$destination = Join-Path $data 'dashboard.json'
$temp = Join-Path $data ('.dashboard-' + [Guid]::NewGuid().ToString('N') + '.tmp')
try {
    [IO.File]::WriteAllText($temp, $json, $utf8)
    if ([IO.File]::Exists($destination)) {
        # PowerShell coerces $null to an empty string for a .NET string parameter.
        [IO.File]::Replace($temp, $destination, [NullString]::Value)
    } else {
        [IO.File]::Move($temp, $destination)
    }
} finally {
    if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
}
Write-Host 'Local snapshot updated. Open Widgets or select Try again to reload.'
