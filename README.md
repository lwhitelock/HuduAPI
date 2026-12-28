
## Release Notes
https://github.com/lwhitelock/HuduAPI/releases

## Installation

    install-module HuduAPI

## Request errors and retries

Configure the session with [Set-HuduRequestOption](Docs/Set-HuduRequestOption.md).
[Set-HapiErrorsDirectory](Docs/Set-HapiErrorsDirectory.md) enables detailed log files and shares the same
`SkipRetry` and `ErrorMode` settings. Most migrations only need these two presets:

```powershell
# Quiet: skip ordinary retries, print nothing, and write no error files.
Set-HapiErrorsDirectory -SkipRetry $true | Out-Null

# Normal: restore console/file diagnostics and retries without stopping the migration.
Set-HapiErrorsDirectory -SkipRetry $false | Out-Null
```

Setting `SkipRetry` explicitly chooses `Silent` for true and `Continue` for false, replacing any previous
Silent or Throw selection. An explicitly supplied `ErrorMode` overrides that preset, so catchable errors are one call away:

```powershell
Set-HapiErrorsDirectory -SkipRetry $false -ErrorMode Throw | Out-Null
```

Use `try/catch` around requests in Throw mode. Calling `-SkipRetry $false` again restores the normal non-terminating behavior.
Both setters apply these presets. Omitting SkipRetry and ErrorMode preserves the current behavior, such as when only changing the log path or color.

Choose one of three error modes. The default is **Continue**, which uses `Write-Error -ErrorAction Continue`.

| ErrorMode | Failure body / configured log files | Final failure | Script behavior |
| --- | --- | --- | --- |
| `Continue` (default) | Printed / logged | Emits a non-terminating error; returns `$null` | Keeps going, even under an inherited or outer `-ErrorAction Stop` |
| `Silent` | Suppressed | Returns `$null` without emitting an error | Keeps going; retries still apply |
| `Throw` | Printed / logged | Throws the final original error for `try/catch` | Can stop the script if uncaught |

Modes apply after the configured retry, or immediately for a 404. A successful retry returns its result without emitting or
throwing an error. Continue and Throw still print diagnostics from earlier failed attempts; Silent suppresses those too.
When there is no response body, diagnostics use the exception message. Disk logging is enabled only by configuring a log directory.

Continue explicitly uses a non-terminating action, so a caller's or the module's `$ErrorActionPreference = 'Stop'`,
or a common `-ErrorAction Stop` on an outer command, does not escalate handled request failures.
Use `-ErrorMode Throw` to opt into catchable failures. The common `-ErrorAction` does not select or save the session error mode.

### Skip options take precedence

Both skip options default to `$false`. They override the selected error mode with **Silent** for affected requests,
including when Throw is configured. "Any" covers either boolean value. Ordinary failures exclude 404 and rate limiting.

| SkipRetry | SkipPostRetry | Request method | Ordinary retry | Effective error policy |
| --- | --- | --- | --- | --- |
| `$false` | `$false` | Any | Once | Selected ErrorMode |
| `$false` | `$true` | POST | None | Silent |
| `$false` | `$true` | Other methods | Once | Selected ErrorMode |
| `$true` | Any | Any | None | Silent |

Silent requests return `$null` on failure without printing the body, writing a log file, emitting an error, or throwing.
Setting `SkipRetry` to false restores Continue unless an ErrorMode is supplied in the same call.
`SkipPostRetry` preserves the selected mode and only affects POST requests; if it remains enabled, POST failures stay silent.

### Retry timing and special responses

| Failure | No applicable skip option | Applicable skip option enabled | Policy after final failure |
| --- | --- | --- | --- |
| Ordinary failure | Retry once after `RetryDelaySeconds` | No retry | Selected ErrorMode, or Silent when skipped |
| 404 / Not Found | No retry | No retry | Selected ErrorMode, or Silent when skipped |
| Rate limited / 429 | Wait for the next window plus jitter; retry once | Still waits and retries once | Selected ErrorMode, or Silent when skipped |

Silent mode and skip options also suppress rate-limit sleep notices.
`RetryDelaySeconds` defaults to 5 (allowed: 0–3600). `RateLimitWindowSeconds` defaults to 300 (allowed: 1–3600),
with windows counted from midnight. These settings change timing without changing error-mode precedence.
Configuring a log directory adds detailed disk diagnostics for failures that are not suppressed; `Color` changes their host color.

```powershell
# Default: display failures and continue the migration.
Set-HuduRequestOption -ErrorMode Continue | Out-Null

# Keep retrying, but suppress failure output.
Set-HuduRequestOption -ErrorMode Silent | Out-Null

# Skip ordinary retries and suppress failures, even if Throw was configured earlier.
Set-HuduRequestOption -SkipRetry $true | Out-Null

# Restore normal retries and non-terminating errors.
Set-HapiErrorsDirectory -SkipRetry $false | Out-Null

# Re-enable retries and explicitly opt into catchable failures.
Set-HuduRequestOption -SkipRetry $false -SkipPostRetry $false -ErrorMode Throw | Out-Null
try {
    Get-HuduCompanies -Id 42
} catch {
    Write-Warning $_.Exception.Message
}
```

## Publishing

Pushing a version tag (for example, `4.1.3`, `v4.1.3`, or `4.1.3-alpha1`)
triggers the publish workflow. ModuleBuilder builds the module into `Output/HuduAPI`
and sets its version and prerelease metadata from the tag, removing an optional
leading `v`. The workflow validates the generated manifest, then publishes to
PowerShell Gallery using PowerShell's `Publish-Module` command and the repository's
`PS_GALLERY_KEY` secret. No third-party metadata or publishing actions are required.

## Languages

Colors and Object types can be referred to using common terms in the following languages
    - English
    - German
    - French
    - Italian
    - Spanish
    - Portuguese
    - Dutch
    - Polish

## Checking if Core Feature is On/Off with Get-HuduFeatureAvailability

Get-HuduFeatureAvailability returns a boolean for every object type except articles. (for articles, it returns a PSCustomObject Like Below).
```
Get-HuduFeatureAvailability -Core_Feature articles
CompanyKB CentralKB
--------- ---------
     True     False
Get-HuduFeatureAvailability -Core_Feature wissensartikel
CompanyKB CentralKB
--------- ---------
    False      True
Get-HuduFeatureAvailability -Core_Feature articoli
CompanyKB CentralKB
--------- ---------
    False     False
Get-HuduFeatureAvailability -Core_Feature artículo
CompanyKB CentralKB
--------- ---------
     True      True
```

All other core object types return True/False

```
Get-HuduFeatureAvailability -Core_Feature photo
False
Get-HuduFeatureAvailability -Core_Feature photograph
True
Get-HuduFeatureAvailability -Core_Feature processes
False
Get-HuduFeatureAvailability -Core_Feature prozedur
True
Get-HuduFeatureAvailability -Core_Feature assets
False
Get-HuduFeatureAvailability -Core_Feature ausruestung
True
Get-HuduFeatureAvailability -Core_Feature passwords
True
Get-HuduFeatureAvailability -Core_Feature credenziali
False
```

## Implemented Commands
	Get-HuduFeatureAvailability
    Copy-HuduProcedure
    Get-HuduActivityLogs
    Get-HuduAPIKey
    Get-HuduAppInfo
    Get-HuduArticles
    Get-HuduAssetLayoutFieldID
    Get-HuduAssetLayouts
    Get-HuduAssets
    Get-HuduBaseURL
    Get-HuduCard
    Get-HuduCompanies
    Get-HuduCompanyFolders
    Get-HuduFolderCleanName
    Get-HuduExpirations
    Get-HuduFlags
    Get-HuduFlagTypes
    Get-HuduExports
    Get-HuduFolderMap
    Get-HuduFolders
    Get-HuduGroups
    Get-HuduIPAddresses
    Get-HuduIntegrationMatchers
    Get-HuduLabelTypes
    Get-HuduLabels
    Get-HuduLists
    Get-HuduNetworks
    Get-HuduMagicDashes
    Get-HuduNetworks
    Get-HuduPasswords
    Get-HuduPasswordFolders
    Get-HuduPasswordShares
    Get-HuduProcedures
    Get-HuduProcedureTasks
    Get-HuduPhotos
    Get-HuduPublicPhotos
    Get-HuduRackStorageItems
    Get-HuduRackStorages
    Get-HuduRelations
    Get-HuduSubFolders
    Get-HuduUploads
    Get-HuduVLANs
    Get-HuduVLANZones
    Get-HuduUsers
    Get-HuduUsers
    Get-HuduVLANs
    Get-HuduVLANZones
    Get-HuduWebsites
    Initialize-HuduFolder
    Invoke-HuduRequest
    Move-HuduArticleCompany
    Move-HuduAssetCompany
    New-HuduAPIKey
    New-HuduArticle
    New-HuduAsset
    New-HuduAssetLayout
    New-HuduBaseURL
    New-HuduCompany
    New-HuduCustomHeaders
    New-HuduFlag
    New-HuduFlagType
    New-HuduFolder
    New-HuduIPAddress
    New-HuduList
    New-HuduLabelType
    New-HuduLabel
    New-HuduNetwork
    New-HuduPassword
    New-HuduPasswordFolder
    New-HuduPasswordShare
    New-HuduPublicPhoto
    New-HuduPhoto
    New-HuduProcedure
    New-HuduProcedureTask
    New-HuduProcedureFromTemplate
    New-HuduRackStorageItem
    New-HuduRackStorage
    New-HuduProcedure
    New-HuduProcedureTask
    New-HuduProcedureFromTemplate
    New-HuduRelation
    New-HuduUpload
    New-HuduVLAN
    New-HuduVLANZone
    New-HuduWebsite
    Remove-HuduAPIKey
    Remove-HuduArticle
    Remove-HuduAsset
    Remove-HuduBaseURL
    Remove-HuduCompany
    Remove-HuduCustomHeaders
    Remove-HuduFlag
    Remove-HuduFlagType
    Remove-HuduLabel
    Remove-HuduLabelType
    Remove-HuduIPAddress
    Remove-HuduList
    Remove-HuduMagicDash
    Remove-HuduNetwork
    Remove-HuduPassword
    Remove-HuduPasswordFolder
    Remove-HuduPasswordShare
    Remove-HuduPhoto
    Remove-HuduProcedure
    Remove-HuduProcedureTask
    Remove-HuduRackStorageItem
    Remove-HuduRackStorage
    Remove-HuduProcedure
    Remove-HuduProcedureTask
    Remove-HuduRelation
    Remove-HuduUpload
    Remove-HuduVLAN
    Remove-HuduVLANZone
    Remove-HuduWebsite
    Save-HuduExports
    Set-HuduArticle
    Set-HuduArticleArchive
    Set-HuduArticlePinned
    Set-HuduArticleUnPinned
    Set-HuduAsset
    Set-HuduAssetArchive
    Set-HuduAssetLayout
    Set-HuduAssetLayoutField
    Set-HuduCompany
    Set-HuduCompanyArchive
    Set-HuduFlag
    Set-HuduFlagType
    Set-HuduLabel
    Set-HuduLabelType
    Set-HuduFolder
    Set-HuduIntegrationMatcher
    Set-HuduIPAddress
    Set-HuduList
    Set-HuduMagicDash
    Set-HuduNetwork
    Set-HuduProcedure
    Set-HuduProcedureTask
    Set-HuduPassword
    Set-HuduPasswordFolder
    Set-HuduPasswordArchive
    Set-HuduPublicPhoto
    Set-HuduPhoto
    Set-HuduVLAN
    Set-HuduVLANZone
    Set-HuduRackStorageItem
    Set-HuduRackStorage
    Set-HuduRequestOption
    Set-HuduVLAN
    Set-HuduVLANZone
    Set-HuduWebsite
    Set-HuduWebsiteArchive
    Start-HuduProcedure
    Start-HuduExport
    Start-HuduS3Export
    Set-HapiErrorsDirectory

## Usage
For examples please see my blog: https://mspp.io/category/hudu/ or this repository https://github.com/lwhitelock/HuduAutomation

After installing the module you will need to get an api key from https://your.hudu.domain/admin/api_keys

    New-HuduAPIKey "YourKey"

    New-HuduBaseURL "https://your.hudu.domain"
 
    Get-HuduAssets -name "Computer-01" -id 1 -assetlayoutid 1 -companyid 1 
    
    New-HuduAsset -name "Computer-01 - Backup Plan 1" -company_id 10 -asset_layout_id 2 -fields $fields
    $fields = @(
		@{
			plan_name = "Backup Plan1"
		},
		@{
			computer_name = "Computer-01"
		})
    
    Set-HuduAsset -name "Computer-01 - Backup Plan 1" -company_id 10 -asset_layout_id 2 -fields $fields -asset_id 100
 
    Get-HuduCompanies -name "Example Co" -phonenumber "0123456789" -website "https://example.com" -city "Town" -state "State" -id_in_integration "1234"
 
    Get-HuduAssetLayouts -name "People" -layoutid 1
    
    New-HuduAssetLayout -name "People" -icon "fas fa-retweet" -color "#fe9620" -icon_color "#ffffff" -include_passwords $false -include_photos $false -include_comments $false -include_files $false -fields $fields
    $fields = @(
		@{
			label = 'Plan Name'
			field_type = 'Text'
			position = 1
		},
		@{
			label = 'Computer Name'
			field_type = 'Text'
			position = 2
		})
	
 
    Get-HuduAssetLayoutFieldID -name "Plan Name" -asset_layout_id 2
 	
    Get-HuduWebsites -name "https://example.com" -websiteid 1
 
    New-HuduWebsite -name "https://example.com" -companyid 1 -notes "Main website" -paused "false" -disabledns "false" -disablessl "false" -disablewhois "false" 

name and companyid are manditory for New-HuduWebsite

    Set-HuduMagicDash -title "My Dash" -company_name "Example Company" -message "Example message" -icon "fas fa-circle" -image_url "https://example.com/example.png" -content_link "https://example.com" -content "<p> This can be html or text and reveals when clicked</p>" -shade "success"

title, message and company_name are mandatory. You can only use one of icon or image_url. You can only use one of content_link or content

    Remove-HuduMagicDash -title "My Dash" -company_name "Example Company" -id 1

You can either user id or you can use title and company_name together


    Get-HuduArticles -name "Test" -id 10 -company_id 20
    
    New-HuduArticle -name "Test" -content "<p>Html content of article</p>" -folder_id 100 -company_id 20
Name and Content are mandatory, folder_id and company_id are optional. Setting no company ID adds to the global KB

## Websites and domains

Website commands also have domain aliases. Both names call the same `/api/v1/websites` endpoints:

| Website command | Domain alias |
| --- | --- |
| `Get-HuduWebsites` | `Get-HuduDomains` |
| `New-HuduWebsite` | `New-HuduDomain` |
| `Set-HuduWebsite` | `Set-HuduDomain` |
| `Remove-HuduWebsite` | `Remove-HuduDomain` |
| `Set-HuduWebsiteArchive` | `Set-HuduDomainArchive` |

```powershell
# Both names return websites and domains when TrackingMode is omitted.
Get-HuduDomains
Get-HuduWebsites -TrackingMode website
Get-HuduDomains -TrackingMode domain

New-HuduDomain -Name 'example.com' -CompanyId 1 -TrackingMode domain -ManualWhois $true -ManualDomainExpires '2027-12-21' -ManualRegistrar 'Example Registrar'
Set-HuduDomain -Id 42 -DisableUptime $true -MuteExpirationAlerts $false
Set-HuduDomainArchive -Id 42 -Archive $true
Remove-HuduDomain -Id 42 -WhatIf
```

The aliases do not choose a tracking mode. `TrackingMode` accepts `website` or `domain` and is omitted from queries and write requests unless supplied. Create and update also support `DisableUptime`, `ManualSSL`, `SSLCertificate`, `ManualWhois`, `ManualDomainExpires` (`yyyy-MM-dd`), `ManualRegistrar`, `MuteDownAlerts`, `MuteExpirationAlerts`, and `Archived`. These new options are omitted unless supplied, and the boolean options send both explicit `$true` and `$false` values as JSON booleans.

Updates send only supplied properties, without fetching or resending the current record. Existing parameter names, string boolean inputs, and positional arguments remain supported. See [Get-HuduWebsites](Docs/Get-HuduWebsites.md), [New-HuduWebsite](Docs/New-HuduWebsite.md), and [Set-HuduWebsite](Docs/Set-HuduWebsite.md) for parameter help.

`TrackingMode` (including the GET filter), `DisableUptime`, the manual SSL/WHOIS options, and the alert-muting options are sent only on **Hudu V2.51.0 or later**. On older versions, supplied options from this group are omitted and the request proceeds with the remaining fields. If no update fields remain, `Set-HuduWebsite` / `Set-HuduDomain` returns without making a request. Existing website operations and archive support remain available.

Set `New-HuduAPIKey` and `New-HuduBaseURL` in either order. Once both are available, the module fetches and caches the Hudu version as a `[version]` object in `$script:Version`, which the website commands use for this check. Setting either connection setting again refreshes the cached version.

## Password sharing links

Use [New-HuduPasswordShare](Docs/New-HuduPasswordShare.md) to create a public sharing link with a required expiry in seconds. The returned object includes the full public URL.

```powershell
$Share = New-HuduPasswordShare -AssetPasswordId 42 -ExpireIn 3600 -OneTimeExpire $true -IncludeUsername $true -IncludeOTP $false
$Share.url

# Retrieve all links, a single link, or a specific page.
Get-HuduPasswordShares -AssetPasswordId 42
Get-HuduPasswordShares -AssetPasswordId 42 -Id $Share.id
Get-HuduPasswordShares -AssetPasswordId 42 -Page 2 -PageSize 25

# Revoke access immediately (prompts for confirmation).
Remove-HuduPasswordShare -AssetPasswordId 42 -Id $Share.id
```

[Get-HuduPasswordShares](Docs/Get-HuduPasswordShares.md) retrieves every page by default. [Remove-HuduPasswordShare](Docs/Remove-HuduPasswordShare.md) also accepts sharing link objects through the pipeline when `-AssetPasswordId` is supplied. Creation and removal support `-WhatIf` and `-Confirm`.

These endpoints require an API key with password access. Creation requires external sharing to be enabled for the account; deletion requires destructive actions to be enabled for the API key. Optional creation fields are omitted unless supplied, and boolean fields accept both `$true` and `$false`.

## Community & Socials

[![Hudu Community](https://img.shields.io/badge/Community-Forum-blue?logo=discourse)](https://community.hudu.com/)
[![Reddit](https://img.shields.io/badge/Reddit-r%2Fhudu-FF4500?logo=reddit)](https://www.reddit.com/r/hudu)
[![YouTube](https://img.shields.io/badge/YouTube-Hudu-red?logo=youtube)](https://www.youtube.com/@hudu1715)
[![X (Twitter)](https://img.shields.io/badge/X-@HuduHQ-black?logo=x)](https://x.com/HuduHQ)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-Hudu_Technologies-0A66C2?logo=linkedin)](https://www.linkedin.com/company/hudu-technologies/)
[![Facebook](https://img.shields.io/badge/Facebook-HuduHQ-1877F2?logo=facebook)](https://www.facebook.com/HuduHQ/)
[![Instagram](https://img.shields.io/badge/Instagram-@huduhq-E4405F?logo=instagram)](https://www.instagram.com/huduhq/)
[![Feature Requests](https://img.shields.io/badge/Feedback-Feature_Requests-brightgreen?logo=github)](https://hudu.canny.io/)

    
    Set-HuduArticle -name "Test" -content "<p>Html content of article</p>" -folder_id 100 -company_id 20 -article_id 10
