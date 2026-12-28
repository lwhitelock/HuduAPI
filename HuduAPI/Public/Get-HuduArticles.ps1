function Get-HuduArticles {
    <#
    .SYNOPSIS
    Get Knowledge Base Articles

    .DESCRIPTION
    Calls Hudu API to retrieve KB articles by Id or a list

    .PARAMETER Id
    Id of the Article

    .PARAMETER CompanyId
    Filter by company id

    .PARAMETER Name
    Filter by name of article

    .PARAMETER Slug
    Filter by slug of article

    .PARAMETER UpdatedAfter
    Get articles Updated After X datetime
    
    .PARAMETER UpdatedBefore
    Get articles Updated Before Y datetime

    .PARAMETER EnableSharing
    Filter by share status (Hudu 2.45.1+). $true returns only publicly shared articles.
    Omit to return articles regardless of share status. On instances below 2.45.1 the
    filter is skipped with a warning rather than sent. $false is passed through unchanged,
    but Hudu stores enable_sharing as null rather than false on articles that are not
    shared, so $false currently matches nothing.

    .EXAMPLE
    Get-HuduArticles -Name 'Article name'
    get-huduarticles -UpdatedAfter $(get-date).AddDays(-3)
    Get-HuduArticles -EnableSharing $true

    #>
    [CmdletBinding()]
    Param (
        [Int]$Id = '',
        [Alias('company_id')]
        [Int]$CompanyId = '',
        [String]$Name = '',
        [String]$Slug,
        [datetime]$UpdatedAfter,
        [datetime]$UpdatedBefore,
        [Alias('enable_sharing')]
        [bool]$EnableSharing
    )

    if ($Id) {
        Invoke-HuduRequest -Method get -Resource "/api/v1/articles/$Id"
    } else {
        $Params = @{}

        if ($CompanyId) { $Params.company_id = $CompanyId }
        if ($Name) { $Params.name = $Name }
        if ($Slug) { $Params.slug = $Slug }
        if ($PSBoundParameters.ContainsKey('EnableSharing')) {
            # Gated at the 2.45.1 release rather than the commit that first added the filter,
            # so the supported floor matches the release this shipped under. Older builds that
            # ignore enable_sharing would return every article, which is the wrong direction to
            # fail for a sharing filter, so skip it and say so instead.
            # Resolved only when the filter is used, so the default path makes no extra call.
            [version]$script:Version = $script:Version ?? [version](((Get-HuduAppInfo).version) ?? '0.0.0')
            if ($script:Version -ge [version]'2.45.1') {
                $Params.enable_sharing = $EnableSharing.ToString().ToLower()
            } else {
                Write-Warning "Get-HuduArticles: -EnableSharing requires Hudu 2.45.1 or above; this instance reports $script:Version. Filter ignored."
            }
        }
        $updatedRange = Convert-ToHuduDateRange -Start $UpdatedAfter -End $UpdatedBefore
        if ($updatedRange -ne ',' -and -$null -ne $updatedRange) {
            $Params.updated_at = $updatedRange
        }
        
        $HuduRequest = @{
            Method   = 'GET'
            Resource = '/api/v1/articles'
            Params   = $Params
        }

        Invoke-HuduRequestPaginated -HuduRequest $HuduRequest -Property articles -pageSize 100
    }
}
