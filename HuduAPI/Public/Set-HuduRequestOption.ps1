function Set-HuduRequestOption {
    <#
    .SYNOPSIS
    Set options for how requests to the Hudu API are made

    .DESCRIPTION
    A failed request (other than a rate-limited one) is retried once after -RetryDelaySeconds. A POST that failed after
    Hudu had already created the record (for example a timeout) then creates it a second time; -SkipPostRetry turns the
    retry off for POST requests only. -SkipRetry skips retries for all methods, using the same setting as
    Set-HapiErrorsDirectory -SkipRetry. Skipped failures are not printed, logged, emitted, or thrown,
    even when ErrorMode Throw is configured. Setting SkipRetry explicitly selects Silent when true and
    Continue when false, unless ErrorMode is also supplied. SkipPostRetry only affects POST retry behavior.

    By default, failed requests print the response body (or exception message), emit the final error using
    Write-Error -ErrorAction Continue, and return null after retries. An inherited Stop preference or an outer
    -ErrorAction Stop does not escalate these handled failures. ErrorMode Continue is the default.
    ErrorMode Silent suppresses failure diagnostics and errors while retaining retries. ErrorMode Throw throws
    the final error for try/catch unless retries are skipped. 404 responses are never retried.

    A rate-limited request waits until the next rate limit window starts (plus a few seconds of jitter), then is retried.
    Windows are -RateLimitWindowSeconds long, counted from midnight.

    Omitted options retain their values, except ErrorMode follows an explicitly supplied SkipRetry unless
    ErrorMode is also supplied. The current options are returned.

    .PARAMETER SkipPostRetry
    Do not retry a failed POST request, except rate-limited requests. Suppresses failure output and logging. Default: $false

    .PARAMETER RetryDelaySeconds
    Seconds to wait before retrying a failed request. Default: 5

    .PARAMETER RateLimitWindowSeconds
    Length of the rate limit window, in seconds. Default: 300

    .PARAMETER SkipRetry
    Do not retry failed requests, except rate-limited requests. Suppresses failure output and logging. Default: $false
    Selects Silent when true and restores Continue when false, unless ErrorMode is explicitly supplied.

    .PARAMETER ErrorMode
    Continue prints failure details, emits the final error with -ErrorAction Continue, and returns null.
    Silent suppresses failure output and logging, returns null, and retains retries. Throw raises the final
    original error after retries. Skip options override all modes with Silent. Default: Continue

    .EXAMPLE
    Set-HuduRequestOption -SkipPostRetry $true

    .EXAMPLE
    Set-HuduRequestOption -RetryDelaySeconds 2 -RateLimitWindowSeconds 60

    .EXAMPLE
    Set-HuduRequestOption -ErrorMode Throw

    .EXAMPLE
    Set-HuduRequestOption -SkipRetry $false -ErrorMode Throw

    .NOTES
    The options last for the session, like the API key and base URL
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Scope = 'Function')]
    [CmdletBinding()]
    Param (
        [bool]$SkipPostRetry,

        [ValidateRange(0, 3600)]
        [int]$RetryDelaySeconds,

        [ValidateRange(1, 3600)]
        [int]$RateLimitWindowSeconds,

        [bool]$SkipRetry,

        [ValidateSet('Continue', 'Silent', 'Throw')]
        [string]$ErrorMode
    )

    if ($PSBoundParameters.ContainsKey('SkipPostRetry')) { $script:SKIP_HAPI_POST_RETRY = $SkipPostRetry }
    if ($PSBoundParameters.ContainsKey('RetryDelaySeconds')) { $script:HAPI_RETRY_DELAY_SECONDS = $RetryDelaySeconds }
    if ($PSBoundParameters.ContainsKey('RateLimitWindowSeconds')) { $script:HAPI_RATE_LIMIT_WINDOW_SECONDS = $RateLimitWindowSeconds } else { $script:HAPI_RATE_LIMIT_WINDOW_SECONDS = 300 } #5-minutes is the default for rack-attack
    if ($PSBoundParameters.ContainsKey('SkipRetry')) {
        $script:SKIP_HAPI_ERROR_RETRY = $SkipRetry
        if (-not $PSBoundParameters.ContainsKey('ErrorMode')) {
            $script:HAPI_ERROR_MODE = if ($SkipRetry) { 'Silent' } else { 'Continue' }
        }
    }
    if ($PSBoundParameters.ContainsKey('ErrorMode')) { $script:HAPI_ERROR_MODE = $ErrorMode }

    [pscustomobject]@{
        SkipPostRetry          = [bool]$script:SKIP_HAPI_POST_RETRY
        RetryDelaySeconds      = $script:HAPI_RETRY_DELAY_SECONDS ?? 5
        RateLimitWindowSeconds = $script:HAPI_RATE_LIMIT_WINDOW_SECONDS ?? 300
        SkipRetry              = [bool]$script:SKIP_HAPI_ERROR_RETRY
        ErrorMode              = $script:HAPI_ERROR_MODE ?? 'Continue'
    }
}
