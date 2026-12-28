function Set-HuduWebsiteArchive {
    <#
    .SYNOPSIS
    Archive or unarchive a website or domain

    .DESCRIPTION
    Uses Hudu API to archive or unarchive a website or domain. Set-HuduDomainArchive is an alias for this command.
    Only the archive state is sent; other fields are omitted.

    .PARAMETER Id
    ID of the website or domain to archive or unarchive

    .PARAMETER Archive
    Boolean of archive status

        .EXAMPLE
    Set-HuduWebsiteArchive -Archive $true -Id 1

    #>
    [CmdletBinding(SupportsShouldProcess)]
    [Alias('Set-HuduDomainArchive')]
    Param (
        [Parameter(Mandatory = $true)]
        [Int]$Id,

        [Parameter(Mandatory = $true)]
        [Alias('Archived')]
        [bool]$Archive
    )
    process {
    
        $Website = [ordered]@{website = [ordered]@{archived = $Archive} }
        
        if ($PSCmdlet.ShouldProcess($Id)) {
            $JSON = $Website | ConvertTo-Json -Depth 10
            Invoke-HuduRequest -Method put -Resource "/api/v1/websites/$Id" -Body $JSON
        }
    }
}
