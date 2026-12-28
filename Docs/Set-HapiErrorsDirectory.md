---
external help file: HuduAPI-help.xml
Module Name: HuduAPI
online version:
schema: 2.0.0
---

# Set-HapiErrorsDirectory

## SYNOPSIS
Enable failed-request log files and set shared request error options.

## SYNTAX

```
Set-HapiErrorsDirectory [[-Path] <String>] [[-skipRetry] <Boolean>] [[-Color] <String>]
 [[-ErrorMode] <String>] [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
By default, failed requests print their response body (or exception message), emit the final error with an explicit Continue action,
and return null after the existing retry behavior. Ambient Stop preferences and outer `-ErrorAction Stop` do not escalate these handled errors.
Calling this cmdlet also writes detailed diagnostics to log files in -Path. Setting a directory is optional.
The body prints without a log directory; full diagnostic details remain available through `-Verbose`.

`SkipRetry` and `ErrorMode` share the session settings used by `Set-HuduRequestOption`.
Only explicitly supplied request options are changed. Updating the path or color preserves the current retry and error modes.
With `-SkipRetry $true`, failure output, logging, error-stream emission, and throwing are suppressed, including explicitly configured Throw.
Skipped requests effectively use ErrorMode Silent. Rate-limited requests still wait and retry once, without printing a sleep notice.
The saved policy resumes when skipping is disabled.
This preserves the quiet default behavior used for expected failures such as duplicate relations.

`-ErrorMode Continue` is the default: it prints the failure body, emits the final error with an explicit Continue action, and returns null.
`-ErrorMode Silent` suppresses failure diagnostics and logging and returns null, while retaining retries.
`-ErrorMode Throw` raises a terminating error for `try/catch`.
The selected mode overrides ambient preferences and outer common `-ErrorAction` parameters; common `-ErrorAction` does not save a session error mode.
The selected mode applies after retries, or immediately for a 404. 404 responses are never retried. Skipped requests suppress every mode.

## EXAMPLES

### Example 1
```powershell
PS C:\> Set-HapiErrorsDirectory
```

Logs failed requests under the local application data folder, in a folder named after the Hudu instance.

### Example 2
```powershell
Set-HapiErrorsDirectory -Path './hudu-errors' -ErrorMode Throw | Out-Null
```

Enables detailed log files and catchable request failures. Use `-ErrorMode Continue` to restore default behavior.

## PARAMETERS

### -Color
Host colour for the logged details.

```yaml
Type: String
Parameter Sets: (All)
Aliases:
Accepted values: Black, DarkBlue, DarkGreen, DarkCyan, DarkRed, DarkMagenta, DarkYellow, Gray, DarkGray, Blue, Green, Cyan, Red, Magenta, Yellow, White, 

Required: False
Position: 2
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Path
Folder for the log files. Defaults to `<LocalApplicationData>/<hudu host>-errors`.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 0
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -skipRetry
Do not retry a failed request (other than a rate-limited one), and suppress failure output, logging, emitted errors, and throwing.
Uses the same setting as `Set-HuduRequestOption -SkipRetry`. Omission preserves the current setting.

```yaml
Type: Boolean
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -ErrorMode
`Continue` prints failure details, emits a non-terminating error, and returns null.
`Silent` suppresses failure diagnostics and logging while retaining retries. `Throw` raises the final error.
Applies after retries and to 404 responses. Skip options override every mode with Silent.
Omission preserves the current setting.

```yaml
Type: String
Parameter Sets: (All)
Aliases:
Accepted values: Continue, Silent, Throw

Required: False
Position: 3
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

### None

## OUTPUTS

### System.Object
## NOTES

## RELATED LINKS
