function Set-HapiErrorsDirectory {
    <#
    .SYNOPSIS
    Enable failed-request log files and set shared request error options.

    .DESCRIPTION
    Failed requests print their response body even without a log directory, unless Silent mode is selected.
    This cmdlet also enables detailed log files. SkipRetry and ErrorMode use the same settings as Set-HuduRequestOption;
    setting SkipRetry true selects silent skipping; setting it false restores logging, retries, and non-terminating
    errors in Continue mode. Supply ErrorMode explicitly to override that preset. Updating only Path or Color
    preserves the current retry and error settings. Skipping retries suppresses all error modes, including Throw.

    .PARAMETER Path
    Log folder. Defaults to the existing folder or a folder under local application data named after the Hudu instance.

    .PARAMETER SkipRetry
    Skip non-rate-limited retries and suppress failure output and logging. Default: $false
    Selects Silent when true and restores Continue when false, unless ErrorMode is explicitly supplied.

    .PARAMETER Color
    Host color for failure diagnostics. Default: DarkCyan

    .PARAMETER ErrorMode
    Continue prints failure details, emits a non-terminating error, and returns null. Silent suppresses failure
    output and logging while retaining retries. Throw raises the final error. Skip options override all modes
    with Silent. Default: Continue

    .EXAMPLE
    Set-HapiErrorsDirectory -Path './hudu-errors' -SkipRetry $true

    .EXAMPLE
    Set-HapiErrorsDirectory -SkipRetry $false

    .EXAMPLE
    Set-HapiErrorsDirectory -SkipRetry $false -ErrorMode Throw
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Scope = 'Function')]
    [CmdletBinding()]
    param(
        [Parameter()][string]$Path=$null,
        [Parameter()][bool]$SkipRetry,
        [Parameter()][ValidateSet("Black","DarkBlue","DarkGreen","DarkCyan","DarkRed","DarkMagenta","DarkYellow","Gray","DarkGray","Blue","Green","Cyan","Red","Magenta","Yellow","White",$null)]
        [string]$Color=$null,
        [Parameter()][ValidateSet('Continue', 'Silent', 'Throw')]
        [string]$ErrorMode)
    if ([string]::IsNullOrWhiteSpace($Path)) {
        $Path = $script:HAPI_ERRORS_DIRECTORY ?? (Join-Path -Path ([Environment]::GetFolderPath('LocalApplicationData')) -ChildPath "$($("$(Get-HuduBaseURL)" -replace "https://",'') -replace "/",'')-errors")
    }
    if (!(Test-Path -Path $Path)) {
        New-Item -ItemType Directory -Path $Path | Out-Null
    }
    try {
        $Path = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).ProviderPath
    } catch {
        $Path = $path
    }
    $script:HAPI_ERRORS_DIRECTORY = $Path

    $requestOptions = @{}
    foreach ($option in @('SkipRetry', 'ErrorMode')) {
        if ($PSBoundParameters.ContainsKey($option)) {
            $requestOptions[$option] = $PSBoundParameters[$option]
        }
    }
    $options = Set-HuduRequestOption @requestOptions
    if ($Color -and @("Black","DarkBlue","DarkGreen","DarkCyan","DarkRed","DarkMagenta","DarkYellow","Gray","DarkGray","Blue","Green","Cyan","Red","Magenta","Yellow","White") -contains $Color) {
        $script:HAPI_ERROR_COLOR = $Color
    } else {
        $script:HAPI_ERROR_COLOR = $script:HAPI_ERROR_COLOR  ?? "DarkCyan"
    }
    return [pscustomobject]@{
        Path        = $script:HAPI_ERRORS_DIRECTORY
        SkipRetry   = $options.SkipRetry
        Color       = $script:HAPI_ERROR_COLOR
        ErrorMode   = $options.ErrorMode
    }
}
