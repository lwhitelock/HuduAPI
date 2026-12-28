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
 [[-SkipRetry] <Boolean>] [[-ErrorMode] <String>]
 [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
A failed request (other than a rate-limited one) is retried once after -RetryDelaySeconds.
A POST that failed after Hudu had already created the record (for example a timeout) then creates it a second time; -SkipPostRetry turns the retry off for POST requests only.
`-SkipRetry` turns off retries for all methods, except rate-limited requests. It shares the setting used by `Set-HapiErrorsDirectory -SkipRetry`.
Both skip options suppress failure output, logging, error-stream emission, and throwing for the affected requests.
They override even an explicitly configured `ErrorMode Throw`, using `ErrorMode Silent` for affected requests.
An explicit `-SkipRetry $true` selects Silent; `-SkipRetry $false` restores Continue, clearing any previous Silent or Throw mode.
Supplying ErrorMode in the same call overrides that preset. SkipPostRetry preserves the selected mode and only affects POST requests.

By default, failed requests print their response body (or exception message if no body is available), emit the final error with
`Write-Error -ErrorAction Continue`, and return null after one retry. The default is `ErrorMode Continue`.
The explicit Continue action preserves script continuation even with an outer `-ErrorAction Stop` or `$ErrorActionPreference = 'Stop'` in a caller or the module.
Printing does not require a log directory and uses the host stream, leaving successful pipeline output unchanged.

There are three modes:

- `Continue` prints failure details, emits the final error with an explicit Continue action, and returns null.
- `Silent` suppresses failure output and logging and returns null, while retaining retries.
- `Throw` prints failure details and throws the final original error after retries for `try/catch`.

Set `-ErrorMode Throw` to raise a terminating error that can be caught with `try/catch`, even with `-ErrorAction SilentlyContinue`.
The selected mode applies after retries are exhausted, or immediately for a 404. Skipped retries suppress all error modes.
404 responses are never retried. A successful retry does not emit or throw an error.
The selected mode takes precedence over ambient preferences and common `-ErrorAction` parameters on outer commands.
Use `-ErrorMode Throw` to opt into terminating request failures; common `-ErrorAction` does not save a session error mode.

A rate-limited request waits until the next rate limit window starts (plus a few seconds of jitter), then is retried.
Windows are -RateLimitWindowSeconds long, counted from midnight.

Omitted options retain their values, except an explicit SkipRetry selects the corresponding mode unless ErrorMode is also supplied.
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
If retries were previously skipped, use `Set-HuduRequestOption -SkipRetry $false -ErrorMode Throw` to enable both together.

### EXAMPLE 4
```powershell
Set-HuduRequestOption -ErrorMode Silent | Out-Null
Get-HuduCompanies -Id 42
```

Suppresses failure diagnostics and errors while retaining retries. Use `-ErrorMode Continue` to restore default behavior.

### EXAMPLE 5
```powershell
Set-HuduRequestOption -SkipRetry $true | Out-Null
Get-HuduCompanies -Id 42 -ErrorAction Stop
```

Skips ordinary retries and suppresses failure diagnostics and errors, even if Throw was previously configured.
Set `-SkipRetry $false` to restore normal diagnostics, retries, and non-terminating errors in Continue mode.
To opt into throwing instead, use `-SkipRetry $false -ErrorMode Throw`.

## PARAMETERS

### -SkipPostRetry
Do not retry a failed POST request.
Suppresses all failure output and errors for POST requests, including Throw mode. Rate-limited requests are still retried.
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
Suppresses failure output, logging, error-stream emission, and throwing. Uses the same setting as `Set-HapiErrorsDirectory -SkipRetry`.
Setting true selects Silent; setting false restores Continue, unless ErrorMode is explicitly supplied in the same call.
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
How to handle failed requests. `Continue` prints failure details, emits the final error with -ErrorAction Continue, and returns null.
`Silent` suppresses failure diagnostics, logging, and errors while retaining retries. `Throw` raises the final original error.
Applies after retries and to 404 responses. Skip options override every mode with Silent.
When supplied together with SkipRetry, ErrorMode takes precedence over the implicit mode preset; SkipRetry true still suppresses request failures.

```yaml
Type: String
Parameter Sets: (All)
Aliases:
Accepted values: Continue, Silent, Throw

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
