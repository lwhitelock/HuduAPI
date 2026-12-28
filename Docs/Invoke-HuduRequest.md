---
external help file: HuduAPI-help.xml
Module Name: HuduAPI
online version:
schema: 2.0.0
---

# Invoke-HuduRequest

## SYNOPSIS
Main Hudu API function

## SYNTAX

```
Invoke-HuduRequest [[-Method] <String>] [[-Resource] <String>] [[-Params] <Hashtable>] [[-Body] <String>]
 [[-Form] <Hashtable>] [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
Calls Hudu API with token.

Failed requests print their response body (or exception message) on the host stream, unless retries are skipped or Silent mode is selected.
By default, failures emit the final original error with `Write-Error -ErrorAction Continue` and return null after one retry.
The explicit Continue action protects script continuation under ambient Stop preferences or outer `-ErrorAction Stop` parameters.
404 responses are never retried. Rate-limited requests wait until the next configured window and retry once.

Choose one session setting with `Set-HuduRequestOption -ErrorMode`:

- `Continue` (default): print failure details, emit the final error with -ErrorAction Continue, and return null.
- `Silent`: suppress failure diagnostics, logging, and errors and return null, while retaining retries.
- `Throw`: print failure details and throw the final original error for `try/catch`.

The selected mode takes precedence over ambient preferences and outer common `-ErrorAction` parameters.
These modes apply after retries are exhausted and to 404 responses. Successful retries do not emit an error.

`Set-HuduRequestOption -SkipRetry $true` suppresses ordinary retries and failure diagnostics for all methods;
`-SkipPostRetry $true` applies only to POST requests. Rate-limit retries remain enabled.
Skip options override every error mode, including Throw, with Silent for affected requests.
Setting SkipRetry explicitly selects Silent for true and restores Continue for false, unless ErrorMode is also supplied.
Use `Set-HapiErrorsDirectory -SkipRetry $false -ErrorMode Throw` to enable retries, log files, and catchable failures together.
`Set-HapiErrorsDirectory` enables detailed log files and can set the same `SkipRetry` and `ErrorMode` options.

## EXAMPLES

### EXAMPLE 1
```
Invoke-HuduRequest -Resource '/api/v1/articles' -Method GET
```

## PARAMETERS

### -Method
GET,POST,DELETE,PUT,etc

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
Default value: GET
Accept pipeline input: False
Accept wildcard characters: False
```

### -Resource
{{ Fill Resource Description }}

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 2
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Params
Hashtable of parameters

```yaml
Type: Hashtable
Parameter Sets: (All)
Aliases:

Required: False
Position: 3
Default value: @{}
Accept pipeline input: False
Accept wildcard characters: False
```

### -Body
JSON encoded body string

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 4
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Form
Multipart form data

```yaml
Type: Hashtable
Parameter Sets: (All)
Aliases:

Required: False
Position: 5
Default value: None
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

## RELATED LINKS
