---
external help file: HuduAPI-help.xml
Module Name: HuduAPI
online version:
schema: 2.0.0
---

# Set-HuduWebsite

## SYNOPSIS
Update a website or domain

## SYNTAX

```
Set-HuduWebsite [-Id] <Int32> [[-Name] <String>] [[-Notes] <String>] [[-Paused] <String>]
 [[-CompanyId] <Int32>] [[-DisableDNS] <String>] [[-DisableSSL] <String>] [[-DisableWhois] <String>]
 [[-EnableDMARC] <String>] [[-EnableDKIM] <String>] [[-EnableSPF] <String>] [[-Slug] <String>]
 [[-TrackingMode] <String>] [[-DisableUptime] <Boolean>] [[-ManualSSL] <Boolean>] [[-SSLCertificate] <String>]
 [[-ManualWhois] <Boolean>] [[-ManualDomainExpires] <String>] [[-ManualRegistrar] <String>]
 [[-MuteDownAlerts] <Boolean>] [[-MuteExpirationAlerts] <Boolean>] [[-Archived] <Boolean>]
 [-ProgressAction <ActionPreference>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## DESCRIPTION
Uses Hudu API to update a website or domain.
Set-HuduDomain is an alias for this command.
Only supplied fields are sent.
Omitted fields retain their existing values, including TrackingMode.
TrackingMode, DisableUptime, manual SSL/WHOIS details, and alert muting require Hudu V2.51.0 or later.
On earlier versions, these options are omitted and the request uses the remaining fields.
If no fields remain to update, the command returns without making a request.

## EXAMPLES

### EXAMPLE 1
```
Set-HuduWebsite -Id 1 -Paused $true
```

### EXAMPLE 2
```
Set-HuduDomain -Id 1 -TrackingMode domain -DisableUptime $true -MuteExpirationAlerts $false
```

## PARAMETERS

### -Id
Id of requested website

```yaml
Type: Int32
Parameter Sets: (All)
Aliases:

Required: True
Position: 1
Default value: 0
Accept pipeline input: False
Accept wildcard characters: False
```

### -Name
Website name (e.g.
https://example.com)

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

### -Notes
Website Notes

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

### -Paused
When true, website monitoring is paused.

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

### -CompanyId
Used to associate website with company

```yaml
Type: Int32
Parameter Sets: (All)
Aliases: company_id

Required: False
Position: 5
Default value: 0
Accept pipeline input: False
Accept wildcard characters: False
```

### -DisableDNS
When true, dns monitoring is paused.

```yaml
Type: String
Parameter Sets: (All)
Aliases: disable_dns

Required: False
Position: 6
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -DisableSSL
When true, ssl cert monitoring is paused.

```yaml
Type: String
Parameter Sets: (All)
Aliases: disable_ssl

Required: False
Position: 7
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -DisableWhois
When true, whois monitoring is paused.

```yaml
Type: String
Parameter Sets: (All)
Aliases: disable_whois

Required: False
Position: 8
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -EnableDMARC
When true, DMARC monitoring is enabled.

```yaml
Type: String
Parameter Sets: (All)
Aliases: enable_dmarc, enable_dmarc_tracking

Required: False
Position: 9
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -EnableDKIM
When true, DKIM monitoring is enabled.

```yaml
Type: String
Parameter Sets: (All)
Aliases: enable_dkim, enable_dkim_tracking

Required: False
Position: 10
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -EnableSPF
When true, SPF monitoring is enabled.

```yaml
Type: String
Parameter Sets: (All)
Aliases: enable_spf, enable_spf_tracking

Required: False
Position: 11
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Slug
Url identifier

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 12
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -TrackingMode
Track this record as a website or domain.
Omitted unless supplied.
Sent only on Hudu V2.51.0 or later.

```yaml
Type: String
Parameter Sets: (All)
Aliases: tracking_mode

Required: False
Position: 13
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -DisableUptime
When true, uptime monitoring is disabled.
Omitted unless supplied.
Sent only on Hudu V2.51.0 or later.

```yaml
Type: Boolean
Parameter Sets: (All)
Aliases: disable_uptime

Required: False
Position: 14
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -ManualSSL
When true, use manually supplied SSL certificate details.
Omitted unless supplied.
Sent only on Hudu V2.51.0 or later.

```yaml
Type: Boolean
Parameter Sets: (All)
Aliases: manual_ssl

Required: False
Position: 15
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -SSLCertificate
Manually supplied SSL certificate text.
Omitted unless supplied.
Sent only on Hudu V2.51.0 or later.

```yaml
Type: String
Parameter Sets: (All)
Aliases: ssl_certificate

Required: False
Position: 16
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -ManualWhois
When true, use manually supplied WHOIS details.
Omitted unless supplied.
Sent only on Hudu V2.51.0 or later.

```yaml
Type: Boolean
Parameter Sets: (All)
Aliases: manual_whois

Required: False
Position: 17
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -ManualDomainExpires
Manual domain expiration date in yyyy-MM-dd format.
Omitted unless supplied.
Sent only on Hudu V2.51.0 or later.

```yaml
Type: String
Parameter Sets: (All)
Aliases: manual_domain_expires

Required: False
Position: 18
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -ManualRegistrar
Manually supplied domain registrar.
Omitted unless supplied.
Sent only on Hudu V2.51.0 or later.

```yaml
Type: String
Parameter Sets: (All)
Aliases: manual_registrar

Required: False
Position: 19
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -MuteDownAlerts
When true, down alerts are muted.
Omitted unless supplied.
Sent only on Hudu V2.51.0 or later.

```yaml
Type: Boolean
Parameter Sets: (All)
Aliases: mute_down_alerts

Required: False
Position: 20
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -MuteExpirationAlerts
When true, expiration alerts are muted.
Omitted unless supplied.
Sent only on Hudu V2.51.0 or later.

```yaml
Type: Boolean
Parameter Sets: (All)
Aliases: mute_expiration_alerts

Required: False
Position: 21
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -Archived
Whether the record is archived.
Omitted unless supplied.

```yaml
Type: Boolean
Parameter Sets: (All)
Aliases:

Required: False
Position: 22
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -WhatIf
Shows what would happen if the cmdlet runs.
The cmdlet is not run.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases: wi

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Confirm
Prompts you for confirmation before running the cmdlet.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases: cf

Required: False
Position: Named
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
