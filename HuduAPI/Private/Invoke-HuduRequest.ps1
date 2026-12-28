function Invoke-HuduRequest {
    <#
    .SYNOPSIS
    Main Hudu API function

    .DESCRIPTION
    Calls Hudu API with token. Failed requests print the response body (or exception message), unless retries
    are skipped or ErrorMode Silent is selected. Continue mode (the default) emits the final error with an
    explicit Continue action and returns null after retries. ErrorMode Throw opts into catchable failures.
    Skip options override all modes with Silent. 404 responses are never retried.

    .PARAMETER Method
    GET,POST,DELETE,PUT,etc

    .PARAMETER Params
    Hashtable of parameters

    .PARAMETER Body
    JSON encoded body string

    .PARAMETER Form
    Multipart form data

    .EXAMPLE
    Invoke-HuduRequest -Resource '/api/v1/articles' -Method GET
    #>
    [CmdletBinding()]
    Param(
        [Parameter()]
        [string]$Method = 'GET',

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$Resource,

        [Parameter()]
        [hashtable]$Params = @{},

        [Parameter()]
        [string]$Body,

        [Parameter()]
        [hashtable]$Form
    )

    $HuduAPIKey = Get-HuduApiKey
    $HuduBaseURL = Get-HuduBaseURL

    # Assemble parameters
    $ParamCollection = [System.Web.HttpUtility]::ParseQueryString([String]::Empty)

    # Sort parameters
    foreach ($Item in ($Params.GetEnumerator() | Sort-Object -CaseSensitive -Property Key)) {
        $ParamCollection.Add($Item.Key, $Item.Value)
    }

    # Query string
    $Request = $ParamCollection.ToString()

    $Headers = @{
        'x-api-key' = (New-Object PSCredential 'user', $HuduAPIKey).GetNetworkCredential().Password;
    }

    if (($Script:Int_HuduCustomHeaders | Measure-Object).count -gt 0){

        foreach($Entry in $Int_HuduCustomHeaders.GetEnumerator()) {
            $Headers[$Entry.Name] = $Entry.Value
        }
    }

    $ContentType = 'application/json; charset=utf-8'

    $Uri = '{0}{1}' -f $HuduBaseURL, $Resource
    # Make API call URI
    if ($Request) {
        $UriBuilder = [System.UriBuilder]$Uri
        $UriBuilder.Query = $Request
        $Uri = $UriBuilder.Uri
    }
    Write-Verbose ( '{0} [{1}]' -f $Method, $Uri )

    # Reuse connections while keeping each call's headers and cookies independent.
    if (-not $Script:Int_HuduWebSession) {
        $Script:Int_HuduWebSession = [Microsoft.PowerShell.Commands.WebRequestSession]::new()
        $Script:Int_HuduDefaultUserAgent = $Script:Int_HuduWebSession.UserAgent
    }
    $Script:Int_HuduWebSession.Headers.Clear()
    $Script:Int_HuduWebSession.UserAgent = $Script:Int_HuduDefaultUserAgent
    Clear-HuduRequestCookies -Session $Script:Int_HuduWebSession

    $RestMethod = @{
        Method      = $Method
        Uri         = $Uri
        Headers     = $Headers
        ContentType = $ContentType
        WebSession  = $Script:Int_HuduWebSession
    }

    if ($Body) {
        $RestMethod.Body = $Body
        Write-Verbose $Body
    }

    if ($Form) {
        $RestMethod.Form = $Form
        Write-Verbose ( $Form | Out-String )
    }

    $skipRetry = [bool]$script:SKIP_HAPI_ERROR_RETRY -or ($script:SKIP_HAPI_POST_RETRY -and $Method -eq 'POST')
    # Skip options override the effective policy without replacing the saved session settings.
    $errorMode = if ($skipRetry) { 'Silent' } else { $script:HAPI_ERROR_MODE ?? 'Continue' }
    for ($attempt = 0; $attempt -lt 2; $attempt++) {
        try {
            $Results = Invoke-RestMethod @RestMethod -ErrorAction Stop
            return $Results
        } catch {
            $requestError = $_
            $errorMessage = $requestError.Exception.Message
            $rateLimited = $errorMessage -ilike '*Retry later*' -or $errorMessage -ilike '*429*Too Many Requests*'
            $notFound = $errorMessage -ilike '*Not Found*'
            # Rate-limit retries remain enabled even when other retries are skipped.
            $retry = $attempt -eq 0 -and ($rateLimited -or (-not $skipRetry -and -not $notFound))
            $retryDelay = $script:HAPI_RETRY_DELAY_SECONDS ?? 5

            if ($errorMode -ne 'Silent') {
                $resolution = if (-not $retry) { 'No further retries.' }
                    elseif ($rateLimited) { 'Waiting for the next rate limit window.' }
                    else { "Trying again in $retryDelay seconds." }
                $errorName = "$($resource ?? 'general')-$($method ?? 'unknown')"
                if ($attempt -gt 0) { $errorName += '-retry' }
                Write-APIErrorObject -Name $errorName -ErrorObject @{
                    exception = $requestError
                    request = "$Method $Uri"
                    resolution = $resolution
                }
            }

            if (-not $retry) {
                switch ($errorMode) {
                    'Continue' { Write-Error -ErrorRecord $requestError -ErrorAction Continue }
                    'Throw' { $PSCmdlet.ThrowTerminatingError($requestError) }
                }
                return $null
            }

            if ($rateLimited) {
                $windowLength = $script:HAPI_RATE_LIMIT_WINDOW_SECONDS ?? 300
                $secondsIntoWindow = [int][math]::Floor((Get-Date).TimeOfDay.TotalSeconds) % $windowLength
                $secondsUntilNextWindow = [math]::Max(0, $windowLength - $secondsIntoWindow)
                $jitter = Get-Random -Minimum 1 -Maximum 5
                $totalSleep = [math]::Max(0, $secondsUntilNextWindow + $jitter)
                if ($errorMode -ne 'Silent') {
                    Write-Host "Hudu API Rate limited; Sleeping for $totalSleep seconds to wait for next rate limit window..."
                }
                Start-Sleep -Seconds $totalSleep
            } else {
                Start-Sleep -Seconds $retryDelay
            }

            # Clear response cookies before retrying while preserving connection reuse.
            Clear-HuduRequestCookies -Session $Script:Int_HuduWebSession
        }
    }
}

function Clear-HuduRequestCookies {
    param([Microsoft.PowerShell.Commands.WebRequestSession]$Session)

    if ($Session.Cookies.Count -eq 0) { return }
    if ($Session.Cookies.PSObject.Methods['GetAllCookies']) {
        # Expire in place: replacing the container would reset the pooled HTTP client.
        foreach ($cookie in $Session.Cookies.GetAllCookies()) { $cookie.Expired = $true }
    } else {
        # PowerShell 7.0's runtime has no GetAllCookies or persistent WebSession client.
        $Session.Cookies = [System.Net.CookieContainer]::new()
    }
}
