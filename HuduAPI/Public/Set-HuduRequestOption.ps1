function Set-HuduRequestOption {
    <#
    .SYNOPSIS
    Set options for how requests to the Hudu API are made

    .DESCRIPTION
    A failed request (other than a rate-limited one) is retried once after -RetryDelaySeconds. A POST that failed after
    Hudu had already created the record (for example a timeout) then creates it a second time; -SkipPostRetry turns the
    retry off for POST requests only. -SkipRetry skips retries for all methods, using the same setting as
    Set-HapiErrorsDirectory -SkipRetry. Skipped failures are not printed or logged.

    By default, failed requests print the response body (or exception message) and return null after retries.
    -ErrorMode WriteError emits the final error on PowerShell's error stream, honoring -ErrorAction.
    -ErrorMode Throw throws the final error so it can be caught with try/catch. Both modes also apply when
    retries are skipped and to 404 responses, which are never retried. Default: Continue (no error emitted).

    A rate-limited request waits until the next rate limit window starts (plus a few seconds of jitter), then is retried.
    Windows are -RateLimitWindowSeconds long, counted from midnight.

    Only the options passed are changed. The current options are returned.

    .PARAMETER SkipPostRetry
    Do not retry a failed POST request, except rate-limited requests. Suppresses failure output and logging. Default: $false

    .PARAMETER RetryDelaySeconds
    Seconds to wait before retrying a failed request. Default: 5

    .PARAMETER RateLimitWindowSeconds
    Length of the rate limit window, in seconds. Default: 300

    .PARAMETER SkipRetry
    Do not retry failed requests, except rate-limited requests. Suppresses failure output and logging. Default: $false

    .PARAMETER ErrorMode
    Continue returns null without emitting an error. WriteError emits the final error and honors -ErrorAction.
    Throw raises a terminating error. Retries happen before the selected mode is applied. Default: Continue

    .EXAMPLE
    Set-HuduRequestOption -SkipPostRetry $true

    .EXAMPLE
    Set-HuduRequestOption -RetryDelaySeconds 2 -RateLimitWindowSeconds 60

    .EXAMPLE
    Set-HuduRequestOption -SkipRetry $true -ErrorMode Throw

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

        [ValidateSet('Continue', 'WriteError', 'Throw')]
        [string]$ErrorMode
    )

    if ($PSBoundParameters.ContainsKey('SkipPostRetry')) { $script:SKIP_HAPI_POST_RETRY = $SkipPostRetry }
    if ($PSBoundParameters.ContainsKey('RetryDelaySeconds')) { $script:HAPI_RETRY_DELAY_SECONDS = $RetryDelaySeconds }
    if ($PSBoundParameters.ContainsKey('RateLimitWindowSeconds')) { $script:HAPI_RATE_LIMIT_WINDOW_SECONDS = $RateLimitWindowSeconds }
    if ($PSBoundParameters.ContainsKey('SkipRetry')) { $script:SKIP_HAPI_ERROR_RETRY = $SkipRetry }
    if ($PSBoundParameters.ContainsKey('ErrorMode')) { $script:HAPI_ERROR_MODE = $ErrorMode }

    [pscustomobject]@{
        SkipPostRetry          = [bool]$script:SKIP_HAPI_POST_RETRY
        RetryDelaySeconds      = $script:HAPI_RETRY_DELAY_SECONDS ?? 5
        RateLimitWindowSeconds = $script:HAPI_RATE_LIMIT_WINDOW_SECONDS ?? 300
        SkipRetry              = [bool]$script:SKIP_HAPI_ERROR_RETRY
        ErrorMode              = $script:HAPI_ERROR_MODE ?? 'Continue'
    }
}
