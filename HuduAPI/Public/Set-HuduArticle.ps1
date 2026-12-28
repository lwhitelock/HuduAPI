function Set-HuduArticle {
    <#
    .SYNOPSIS
    Update a Knowledge Base Article

    .DESCRIPTION
    Uses Hudu API to update KB Article

    .PARAMETER Name
    Name of the Article

    .PARAMETER Content
    Article Content

    .PARAMETER EnableSharing
    turn sharing back off. Omit to leave the article's current share status unchanged.

    .PARAMETER FolderId
    Used to associate article with folder

    .PARAMETER CompanyId
    Used to associate article with company

    .PARAMETER ArticleId
    Id of the requested article

    .PARAMETER Slug
    Url identifier

    .EXAMPLE
    Set-HuduArticle -ArticleId 1 -Name 'Article Name' -Content '<h1>New article contents</h1>'

    .EXAMPLE
    Set-HuduArticle -ArticleId 1 -EnableSharing:$false

    .NOTES
    -EnableSharing publishes the article to a URL readable without authentication. Avoid
    setting it from bulk or migration scripts, where one wrong record is published silently;
    prefer deliberate, per-article use.

    #>
    [CmdletBinding(SupportsShouldProcess)]
    Param (
        [String]$Name,

        [String]$Content,
        [switch]$EnableSharing,

        [Alias('folder_id')]
        [Nullable[int]]$FolderId,

        [Alias('company_id')]
        [Nullable[int]]$CompanyId,

        [Alias('article_id', 'id')]
        [Parameter(Mandatory = $true)]
        [Int]$ArticleId,

        [string]$Slug
    )
    
    $Object = Get-HuduArticles -Id $ArticleId
    $Article = [ordered]@{article = $Object.article }

    if ($Name) {
        $Article.article.name = $Name
    }
    
    if ($Content) {
        $Article.article.content = $Content
    }
    
    if ($PSBoundParameters.ContainsKey('FolderId')) {
        $Article.article.folder_id = $FolderId
    }

    if ($PSBoundParameters.ContainsKey('CompanyId')) {
        $Article.article.company_id = $CompanyId
    }

    if ($PSBoundParameters.ContainsKey('EnableSharing')) {
        $Article.article.enable_sharing = $EnableSharing.IsPresent
    }

    if ($Slug) {
        $Article.article.slug = $Slug
    }

    $JSON = $Article | ConvertTo-Json -Depth 10

    if ($PSCmdlet.ShouldProcess($Name)) {
        Invoke-HuduRequest -Method put -Resource "/api/v1/articles/$ArticleId" -Body $JSON
    }
}
