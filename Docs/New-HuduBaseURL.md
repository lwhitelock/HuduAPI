---
external help file: HuduAPI-help.xml
Module Name: HuduAPI
online version:
schema: 2.0.0
---

# New-HuduBaseURL

## SYNOPSIS
Set Hudu Base URL

## SYNTAX

```
New-HuduBaseURL [[-BaseURL] <String>] [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
In order to access the Hudu API the Base URL must be set
Once both the base URL and API key are set, the Hudu version is cached in the module's script:Version variable.
Either connection setting can be supplied first.

## EXAMPLES

### EXAMPLE 1
```
New-HuduBaseURL -BaseURL https://demo.huducloud.com
```

## PARAMETERS

### -BaseURL
Url with no trailing slash e.g.
https://demo.huducloud.com

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
Default value: None
Accept pipeline input: True (ByValue)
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
General notes

## RELATED LINKS
