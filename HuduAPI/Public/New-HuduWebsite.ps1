function New-HuduWebsite {
    <#
    .SYNOPSIS
    Create a website or domain

    .DESCRIPTION
    Uses Hudu API to create a website or domain. New-HuduDomain is an alias for this command.
    Only supplied fields are sent. The alias does not set TrackingMode; omit it to use the server default.
    TrackingMode, DisableUptime, manual SSL/WHOIS details, and alert muting require Hudu V2.51.0 or later.
    On earlier versions, these options are omitted and the request uses the remaining fields.

    .PARAMETER Name
    Website name (e.g. https://domain.com)

    .PARAMETER Notes
    Used to add additional notes to a website

    .PARAMETER Paused
    When true, website monitoring is paused

    .PARAMETER CompanyId
    Used to associate website with company

    .PARAMETER DisableDNS
    When true, dns monitoring is paused.

    .PARAMETER DisableSSL
    When true, ssl cert monitoring is paused.

    .PARAMETER DisableWhois
    When true, whois monitoring is paused.

    .PARAMETER EnableDMARC
    When true, DMARC monitoring is enabled.
    
    .PARAMETER EnableDKIM
    When true, DKIM monitoring is enabled.
    
    .PARAMETER EnableSPF
    When true, SPF monitoring is enabled.

    .PARAMETER Slug
    Url identifier

    .PARAMETER TrackingMode
    Track this record as a website or domain. Omit to use the server default. Sent only on Hudu V2.51.0 or later.

    .PARAMETER DisableUptime
    When true, uptime monitoring is disabled. Omitted unless supplied. Sent only on Hudu V2.51.0 or later.

    .PARAMETER ManualSSL
    When true, use manually supplied SSL certificate details. Omitted unless supplied. Sent only on Hudu V2.51.0 or later.

    .PARAMETER SSLCertificate
    Manually supplied SSL certificate text. Omitted unless supplied. Sent only on Hudu V2.51.0 or later.

    .PARAMETER ManualWhois
    When true, use manually supplied WHOIS details. Omitted unless supplied. Sent only on Hudu V2.51.0 or later.

    .PARAMETER ManualDomainExpires
    Manual domain expiration date in yyyy-MM-dd format. Omitted unless supplied. Sent only on Hudu V2.51.0 or later.

    .PARAMETER ManualRegistrar
    Manually supplied domain registrar. Omitted unless supplied. Sent only on Hudu V2.51.0 or later.

    .PARAMETER MuteDownAlerts
    When true, down alerts are muted. Omitted unless supplied. Sent only on Hudu V2.51.0 or later.

    .PARAMETER MuteExpirationAlerts
    When true, expiration alerts are muted. Omitted unless supplied. Sent only on Hudu V2.51.0 or later.

    .PARAMETER Archived
    Whether the record is archived. Omitted unless supplied.

    .EXAMPLE
    New-HuduWebsite -CompanyId 1 -Name https://domain.com

    .EXAMPLE
    New-HuduDomain -CompanyId 1 -Name domain.com -TrackingMode domain -ManualWhois $true -ManualDomainExpires '2027-12-21' -ManualRegistrar 'Example Registrar'

    #>
    [CmdletBinding(SupportsShouldProcess)]
    [Alias('New-HuduDomain')]
    Param (
        [Parameter(Mandatory = $true)]
        [String]$Name,

        [String]$Notes = '',

        [String]$Paused = '',

        [Alias('company_id')]
        [Parameter(Mandatory = $true)]
        [Int]$CompanyId,

        [Alias('disable_dns')]
        [String]$DisableDNS = '',

        [Alias('disable_ssl')]
        [String]$DisableSSL = '',

        [Alias('disable_whois')]
        [String]$DisableWhois = '',

        [Alias('enable_dmarc', 'enable_dmarc_tracking')]
        [String]$EnableDMARC = '',

        [Alias('enable_dkim', 'enable_dkim_tracking')]
        [String]$EnableDKIM = '',

        [Alias('enable_spf', 'enable_spf_tracking')]
        [String]$EnableSPF = '',

        [string]$Slug,

        [Alias('tracking_mode')]
        [ValidateSet('website', 'domain')]
        [string]$TrackingMode,

        [Alias('disable_uptime')]
        [bool]$DisableUptime,

        [Alias('manual_ssl')]
        [bool]$ManualSSL,

        [Alias('ssl_certificate')]
        [string]$SSLCertificate,

        [Alias('manual_whois')]
        [bool]$ManualWhois,

        [Alias('manual_domain_expires')]
        [string]$ManualDomainExpires,

        [Alias('manual_registrar')]
        [string]$ManualRegistrar,

        [Alias('mute_down_alerts')]
        [bool]$MuteDownAlerts,

        [Alias('mute_expiration_alerts')]
        [bool]$MuteExpirationAlerts,

        [bool]$Archived
    )

    $Website = [ordered]@{website = [ordered]@{} }

    $Fields = [ordered]@{
        Name                 = 'name'
        Notes                = 'notes'
        Paused               = 'paused'
        CompanyId            = 'company_id'
        DisableDNS           = 'disable_dns'
        DisableSSL           = 'disable_ssl'
        DisableWhois         = 'disable_whois'
        EnableDMARC          = 'enable_dmarc_tracking'
        EnableDKIM           = 'enable_dkim_tracking'
        EnableSPF            = 'enable_spf_tracking'
        Slug                 = 'slug'
        Archived             = 'archived'
    }
    if ($script:Version -ge [version]'2.51.0') {
        $Fields['TrackingMode'] = 'tracking_mode'
        $Fields['DisableUptime'] = 'disable_uptime'
        $Fields['ManualSSL'] = 'manual_ssl'
        $Fields['SSLCertificate'] = 'ssl_certificate'
        $Fields['ManualWhois'] = 'manual_whois'
        $Fields['ManualDomainExpires'] = 'manual_domain_expires'
        $Fields['ManualRegistrar'] = 'manual_registrar'
        $Fields['MuteDownAlerts'] = 'mute_down_alerts'
        $Fields['MuteExpirationAlerts'] = 'mute_expiration_alerts'
    }
    foreach ($ParameterName in $Fields.Keys) {
        if ($PSBoundParameters.ContainsKey($ParameterName)) {
            $Value = $PSBoundParameters[$ParameterName]
            if ($ParameterName -eq 'TrackingMode') { $Value = $Value.ToLowerInvariant() }
            $Website.website[$Fields[$ParameterName]] = $Value
        }
    }

    $JSON = $Website | ConvertTo-Json

    if ($PSCmdlet.ShouldProcess($Name)) {
        Invoke-HuduRequest -Method post -Resource '/api/v1/websites' -Body $JSON
    }
}
