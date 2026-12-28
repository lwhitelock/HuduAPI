
function Write-APIErrorObject {
    param (
        [Parameter(Mandatory)]
        [object]$ErrorObject,

        [Parameter()]
        [string]$Name = "unnamed",

        [Parameter()]
        [ValidateSet("Black","DarkBlue","DarkGreen","DarkCyan","DarkRed","DarkMagenta","DarkYellow","Gray","DarkGray","Blue","Green","Cyan","Red","Magenta","Yellow","White")]
        [string]$Color

    )
    <#
    .SYNOPSIS
    Prints a response body or exception message and optionally logs detailed diagnostics.
#>
    $errorMessage = $ErrorObject.exception.ErrorDetails.Message
    if ([string]::IsNullOrWhiteSpace($errorMessage)) {
        $errorMessage = $ErrorObject.exception.Exception.Message
    }
    $hostColor = if ($script:HAPI_ERROR_COLOR) { $script:HAPI_ERROR_COLOR }
        elseif ($Color) { $Color }
        else { 'DarkCyan' }
    Write-Host $errorMessage -ForegroundColor $hostColor

    $stringOutput = try {
        $ErrorObject | Format-List -Force | Out-String
    } catch {
        "Failed to stringify object: $_"
    }

    $propertyDump = try {
        $props = $ErrorObject | Get-Member -MemberType Properties | Select-Object -ExpandProperty Name
        $lines = foreach ($p in $props) {
            try {
                "$p = $($ErrorObject.$p)"
            } catch {
                "$p = <unreadable>"
            }
        }
        $lines -join "`n"
    } catch {
        "Failed to enumerate properties: $_"
    }

    $logContent = @"
==== RESPONSE ERROR ====
$errorMessage

==== OBJECT STRING ====
$stringOutput

==== PROPERTY DUMP ====
$propertyDump
"@
    Write-Verbose $logContent
    # Detailed disk logging is opt-in, enabled by calling Set-HapiErrorsDirectory.
    if ([string]::IsNullOrWhiteSpace($script:HAPI_ERRORS_DIRECTORY)) { return }

    $SafeName = ($Name -replace '[\\/:*?"<>|]', '_') -replace '\s+', ''
    if ($SafeName.Length -gt 60) {
        $SafeName = $SafeName.Substring(0, 60)
    }
    $fullPath = Join-Path $script:HAPI_ERRORS_DIRECTORY "${SafeName}_error_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"
    try {
        Set-Content -LiteralPath $fullPath -Value $logContent -Encoding UTF8 -ErrorAction Stop
        Write-Host "Error written to $fullPath" -ForegroundColor $hostColor
    } catch {
        # Diagnostics must not replace the request error or change the selected error mode.
        Write-Verbose "Unable to write Hudu error log: $_"
    }
}
