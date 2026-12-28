function Get-HuduWebsites {
    <#
	.SYNOPSIS
	Get a list of websites and domains

	.DESCRIPTION
	Calls Hudu API to get websites and domains. Get-HuduDomains is an alias for this command.
    TrackingMode is omitted unless supplied, so both websites and domains are returned by default.

	.PARAMETER Name
	Filter websites by name

	.PARAMETER WebsiteId
	ID of website or domain

	.PARAMETER Slug
	Filter by url slug

    .PARAMETER Search
    Filter by search query

    .PARAMETER UpdatedAfter
    Get Websites Refreshed or Monitored After X datetime
    
    .PARAMETER UpdatedBefore
    Get Websites Refreshed or Monitored Before Y datetime

    .PARAMETER TrackingMode
    Filter the collection by website or domain. Sent only on Hudu V2.51.0 or later; omitted on earlier versions.

	.EXAMPLE
	Get-HuduWebsites -Search 'domain.com'
    Get-HuduWebsites -UpdatedAfter $(get-date).AddMinutes(-12)
    Get-HuduWebsites -UpdatedBefore $(get-date).AddDays(-7)

    .EXAMPLE
    Get-HuduDomains -TrackingMode domain

	#>
    [CmdletBinding()]
    [Alias('Get-HuduDomains')]
    Param (
        [String]$Name,
        [Alias('website_id','Id')]
        [Int]$WebsiteId,
        [String]$Slug,
        [string]$Search,
        [datetime]$UpdatedAfter,
        [datetime]$UpdatedBefore,
        [Alias('tracking_mode')]
        [ValidateSet('website', 'domain')]
        [string]$TrackingMode
    )

    if ($WebsiteId) {
        Invoke-HuduRequest -Method get -Resource "/api/v1/websites/$($WebsiteId)"
    } else {
        $Params = @{}
        if ($Name) { $Params.name = $Name }
        if ($Slug) { $Params.slug = $Slug }
        if ($Search) { $Params.search = $Search }
        if ($script:Version -ge [version]'2.51.0' -and $PSBoundParameters.ContainsKey('TrackingMode')) {
            $Params.tracking_mode = $TrackingMode.ToLowerInvariant()
        }
        $updatedRange = Convert-ToHuduDateRange -Start $UpdatedAfter -End $UpdatedBefore
        if ($null -ne $updatedRange -and $updatedRange -ne ',') {
            $Params.updated_at = $updatedRange
        }
        $HuduRequest = @{
            Method   = 'GET'
            Resource = '/api/v1/websites'
            Params   = $Params
        }
        Invoke-HuduRequestPaginated -HuduRequest $HuduRequest
    }
}
