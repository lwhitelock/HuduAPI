---
external help file: HuduAPI-help.xml
Module Name: HuduAPI
online version:
schema: 2.0.0
---

# Get-HuduWebsites

## SYNOPSIS
Get a list of websites and domains

## SYNTAX

```
Get-HuduWebsites [[-Name] <String>] [[-WebsiteId] <Int32>] [[-Slug] <String>] [[-Search] <String>]
 [[-UpdatedAfter] <DateTime>] [[-UpdatedBefore] <DateTime>] [[-TrackingMode] <String>]
 [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
Calls Hudu API to get websites and domains.
Get-HuduDomains is an alias for this command.
   TrackingMode is omitted unless supplied, so both websites and domains are returned by default.

## EXAMPLES

### EXAMPLE 1
```
Get-HuduWebsites -Search 'domain.com'
   Get-HuduWebsites -UpdatedAfter $(get-date).AddMinutes(-12)
   Get-HuduWebsites -UpdatedBefore $(get-date).AddDays(-7)
```

### EXAMPLE 2
```
Get-HuduDomains -TrackingMode domain
```

## PARAMETERS

### -Name
Filter websites by name

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -WebsiteId
ID of website or domain

```yaml
Type: Int32
Parameter Sets: (All)
Aliases: website_id, Id

Required: False
Position: 2
Default value: 0
Accept pipeline input: False
Accept wildcard characters: False
```

### -Slug
Filter by url slug

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 3
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Search
Filter by search query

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

### -UpdatedAfter
Get Websites Refreshed or Monitored After X datetime

```yaml
Type: DateTime
Parameter Sets: (All)
Aliases:

Required: False
Position: 5
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -UpdatedBefore
Get Websites Refreshed or Monitored Before Y datetime

```yaml
Type: DateTime
Parameter Sets: (All)
Aliases:

Required: False
Position: 6
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -TrackingMode
Filter the collection by website or domain.
Sent only on Hudu V2.51.0 or later; omitted on earlier versions.

```yaml
Type: String
Parameter Sets: (All)
Aliases: tracking_mode

Required: False
Position: 7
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
