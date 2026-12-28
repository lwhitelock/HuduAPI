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

Failed requests print their response body (or exception message) on the host stream, unless retries are skipped.
By default, failures return null after one retry without emitting a PowerShell error, including under `-ErrorAction Stop`.
404 responses return null without retrying. Rate-limited requests wait until the next configured window and retry once.

Use `Set-HuduRequestOption -ErrorMode WriteError` to emit the final original error and honor `-ErrorAction`, or
`Set-HuduRequestOption -ErrorMode Throw` to raise a terminating error that can be caught with `try/catch`.
These modes apply after retries are exhausted, including skipped retries and 404 responses. Successful retries do not emit an error.

`Set-HuduRequestOption -SkipRetry $true` suppresses ordinary retries and failure diagnostics for all methods;
`-SkipPostRetry $true` applies only to POST requests. Rate-limit retries remain enabled.
An explicitly selected `WriteError` or `Throw` mode still applies when diagnostics are suppressed.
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
