---
external help file: HuduAPI-help.xml
Module Name: HuduAPI
online version:
schema: 2.0.0
---

# Set-HuduRequestOption

## SYNOPSIS
Set options for how requests to the Hudu API are made

## SYNTAX

```
Set-HuduRequestOption [[-SkipPostRetry] <Boolean>] [[-RetryDelaySeconds] <Int32>] [[-RateLimitWindowSeconds] <Int32>]
 [[-SkipRetry] <Boolean>] [[-ErrorMode] <String>] [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
A failed request (other than a rate-limited one) is retried once after -RetryDelaySeconds.
A POST that failed after Hudu had already created the record (for example a timeout) then creates it a second time; -SkipPostRetry turns the retry off for POST requests only.
`-SkipRetry` turns off retries for all methods, except rate-limited requests. It shares the setting used by `Set-HapiErrorsDirectory -SkipRetry`.
Both skip options suppress failure output and logging for the affected requests.

By default, failed requests print their response body (or exception message if no body is available) and return null after one retry.
This preserves script continuation even with `-ErrorAction Stop` or `$ErrorActionPreference = 'Stop'`.
Printing does not require a log directory and uses the host stream, leaving successful pipeline output unchanged.

Set `-ErrorMode WriteError` to emit the final original error on PowerShell's error stream, honoring `-ErrorAction` and `$ErrorActionPreference`.
Set `-ErrorMode Throw` to raise a terminating error that can be caught with `try/catch`, even with `-ErrorAction SilentlyContinue`.
The selected mode applies after retries are exhausted, or immediately when retries are skipped or a 404 is returned.
404 responses are never retried. A successful retry does not emit or throw an error.
`-SkipRetry` and `-SkipPostRetry` suppress diagnostics; an explicitly selected `WriteError` or `Throw` mode still applies.

A rate-limited request waits until the next rate limit window starts (plus a few seconds of jitter), then is retried.
Windows are -RateLimitWindowSeconds long, counted from midnight.

Only the options passed are changed.
The current options are returned.
`Set-HapiErrorsDirectory` changes the same `SkipRetry` and `ErrorMode` session settings and preserves omitted options.

## EXAMPLES

### EXAMPLE 1
```
Set-HuduRequestOption -SkipPostRetry $true
```

### EXAMPLE 2
```
Set-HuduRequestOption -RetryDelaySeconds 2 -RateLimitWindowSeconds 60
```

### EXAMPLE 3
```powershell
Set-HuduRequestOption -ErrorMode Throw | Out-Null
try {
    Get-HuduCompanies -Id 42
} catch {
    Write-Warning $_.ErrorDetails.Message
}
```

Enables catchable failures after retries. The error retains the original exception, HTTP response, and response body.

### EXAMPLE 4
```powershell
Set-HuduRequestOption -SkipRetry $true -ErrorMode WriteError | Out-Null
Get-HuduCompanies -Id 42 -ErrorAction Stop
```

Skips ordinary retries and host diagnostics while making the failed request terminate through `-ErrorAction Stop`.
Use `-ErrorMode Continue` to restore the default error behavior.

## PARAMETERS

### -SkipPostRetry
Do not retry a failed POST request.
Suppresses failure output and logging for POST requests. Rate-limited requests are still retried.
Default: $false

```yaml
Type: Boolean
Parameter Sets: (All)
Aliases:

Required: False
Position: 0
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -RetryDelaySeconds
Seconds to wait before retrying a failed request.
Default: 5

```yaml
Type: Int32
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
Default value: 5
Accept pipeline input: False
Accept wildcard characters: False
```

### -RateLimitWindowSeconds
Length of the rate limit window, in seconds.
Default: 300

```yaml
Type: Int32
Parameter Sets: (All)
Aliases:

Required: False
Position: 2
Default value: 300
Accept pipeline input: False
Accept wildcard characters: False
```

### -SkipRetry
Do not retry failed requests for any method, except rate-limited requests.
Suppresses failure output and logging. Uses the same setting as `Set-HapiErrorsDirectory -SkipRetry`.
`SkipPostRetry` remains available for callers that only want to skip POST retries.

```yaml
Type: Boolean
Parameter Sets: (All)
Aliases:

Required: False
Position: 3
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -ErrorMode
How to handle the final failed request. `Continue` returns null without emitting an error.
`WriteError` writes the original error to the error stream and honors `-ErrorAction`.
`Throw` raises a terminating error. Applies after retries, including skipped retries and 404 responses.

```yaml
Type: String
Parameter Sets: (All)
Aliases:
Accepted values: Continue, WriteError, Throw

Required: False
Position: 4
Default value: Continue
Accept pipeline input: False
Accept wildcard characters: False
```

### -ProgressAction
{{ Fill ProgressAction Description }}

```yaml
Type: ActionPreference
Parameter Sets: (All)
Aliases: proga

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### CommonParameters
This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutVariable, -OutBuffer, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](http://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES
The options last for the session, like the API key and base URL

## RELATED LINKS
