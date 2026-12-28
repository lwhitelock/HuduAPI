# Offline request-contract tests. No Hudu instance or credentials are required.
BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '../HuduAPI.psd1') -Force -ErrorAction Stop
}

AfterAll {
    Remove-Module HuduAPI -Force -ErrorAction SilentlyContinue
}

Describe 'Website and domain aliases' {
    It 'exports <Alias> while retaining <Command>' -ForEach @(
        @{ Alias = 'Get-HuduDomains'; Command = 'Get-HuduWebsites' }
        @{ Alias = 'New-HuduDomain'; Command = 'New-HuduWebsite' }
        @{ Alias = 'Set-HuduDomain'; Command = 'Set-HuduWebsite' }
        @{ Alias = 'Remove-HuduDomain'; Command = 'Remove-HuduWebsite' }
        @{ Alias = 'Set-HuduDomainArchive'; Command = 'Set-HuduWebsiteArchive' }
    ) {
        $Export = Get-Command -Name $Alias -Module HuduAPI -ErrorAction Stop
        $Export.CommandType | Should -Be 'Alias'
        $Export.Definition | Should -Be $Command
        (Get-Command -Name $Command -Module HuduAPI).CommandType | Should -Be 'Function'
    }
}

Describe 'Website and domain option version requirements' {
    BeforeEach {
        & (Get-Module HuduAPI) { $script:Version = [version]'2.50.2' }
        Mock Invoke-HuduRequest -ModuleName HuduAPI {
            param($Method, $Resource, $Params, $Body)
            [pscustomobject]@{
                Method = $Method
                Resource = $Resource
                Params = $Params
                Payload = if ($Body) { $Body | ConvertFrom-Json -AsHashtable } else { $null }
            }
        }
    }

    It '<Command> sends identical legacy requests below, at, and above 2.51.0 when new options are omitted' -ForEach @(
        @{ Command = 'Get-HuduWebsites'; Arguments = @{ Name = 'example.com'; Search = 'example' } }
        @{ Command = 'Get-HuduDomains'; Arguments = @{ Name = 'example.com'; Search = 'example' } }
        @{ Command = 'New-HuduWebsite'; Arguments = @{ Name = 'example.com'; CompanyId = 1; Notes = 'Legacy website'; Paused = 'false'; EnableDMARC = 'true' } }
        @{ Command = 'New-HuduDomain'; Arguments = @{ Name = 'example.com'; CompanyId = 1; Notes = 'Legacy website'; Paused = 'false'; EnableDMARC = 'true' } }
        @{ Command = 'Set-HuduWebsite'; Arguments = @{ Id = 42; Notes = 'Legacy website'; Paused = 'false'; EnableDMARC = 'true' } }
        @{ Command = 'Set-HuduDomain'; Arguments = @{ Id = 42; Notes = 'Legacy website'; Paused = 'false'; EnableDMARC = 'true' } }
    ) {
        $RequestSnapshots = @(foreach ($ServerVersion in @('2.50.9', '2.51.0', '2.51.1')) {
            & (Get-Module HuduAPI) { param($Value) $script:Version = [version]$Value } $ServerVersion
            $Request = & $Command @Arguments
            if ($Request.Params) {
                $SortedParams = [ordered]@{}
                foreach ($Key in ($Request.Params.Keys | Sort-Object)) {
                    $SortedParams[$Key] = $Request.Params[$Key]
                }
                $Request.Params = $SortedParams
            }
            $Request | ConvertTo-Json -Depth 10 -Compress
        })

        $RequestSnapshots.Count | Should -Be 3
        $RequestSnapshots[1] | Should -BeExactly $RequestSnapshots[0]
        $RequestSnapshots[2] | Should -BeExactly $RequestSnapshots[0]
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 3 -Exactly
    }

    Context '<Command> create/update options' -ForEach @(
        @{ Command = 'New-HuduWebsite'; RequiredArguments = @{ Name = 'example.com'; CompanyId = 1 }; RequiredCount = 2; Method = 'POST'; Resource = '/api/v1/websites' }
        @{ Command = 'Set-HuduWebsite'; RequiredArguments = @{ Id = 42 }; RequiredCount = 0; Method = 'PUT'; Resource = '/api/v1/websites/42' }
    ) {
        It 'omits <Option> below V2.51.0 and sends the supported fields' -ForEach @(
            @{ Option = 'TrackingMode'; Value = 'domain' }
            @{ Option = 'DisableUptime'; Value = $false }
            @{ Option = 'ManualSSL'; Value = $false }
            @{ Option = 'SSLCertificate'; Value = '' }
            @{ Option = 'ManualWhois'; Value = $false }
            @{ Option = 'ManualDomainExpires'; Value = '' }
            @{ Option = 'ManualRegistrar'; Value = '' }
            @{ Option = 'MuteDownAlerts'; Value = $false }
            @{ Option = 'MuteExpirationAlerts'; Value = $false }
        ) {
            $Options = @{ $Option = $Value }
            $Request = & $Command @RequiredArguments @Options -Notes 'Updated notes'
            $Request.Method | Should -Be $Method
            $Request.Resource | Should -Be $Resource
            $Request.Payload.website.Count | Should -Be ($RequiredCount + 1)
            $Request.Payload.website.notes | Should -Be 'Updated notes'
            Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 1 -Exactly
        }

        It 'allows the new options on Hudu <ServerVersion> using numeric version comparisons' -ForEach @(
            @{ ServerVersion = '2.51.0' }
            @{ ServerVersion = '2.100.0' }
        ) {
            & (Get-Module HuduAPI) { param($Value) $script:Version = [version]$Value } $ServerVersion
            $Request = & $Command @RequiredArguments -TrackingMode domain -DisableUptime $false
            $Request.Payload.website.tracking_mode | Should -BeExactly 'domain'
            $Request.Payload.website.ContainsKey('disable_uptime') | Should -BeTrue
            $Request.Payload.website.disable_uptime | Should -BeFalse
            Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 1 -Exactly
        }

        It 'allows legacy website options and archive state on older versions' {
            $Request = & $Command @RequiredArguments -Notes 'Legacy website' -Paused 'false' -EnableDMARC 'true' -Archived $false
            $Request.Payload.website.notes | Should -Be 'Legacy website'
            $Request.Payload.website.paused | Should -BeExactly 'false'
            $Request.Payload.website.enable_dmarc_tracking | Should -BeExactly 'true'
            $Request.Payload.website.ContainsKey('archived') | Should -BeTrue
            $Request.Payload.website.archived | Should -BeFalse
            $Request.Payload.website.ContainsKey('tracking_mode') | Should -BeFalse
            Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 1 -Exactly
        }
    }

    It 'omits unsupported options through <Command> and preserves supported changes' -ForEach @(
        @{ Command = 'New-HuduDomain'; Arguments = @{ Name = 'example.com'; CompanyId = 1 }; RequiredCount = 2 }
        @{ Command = 'Set-HuduDomain'; Arguments = @{ Id = 42 }; RequiredCount = 0 }
    ) {
        $Request = & $Command @Arguments -tracking_mode domain -manual_ssl $true -Notes 'Updated notes'
        $Request.Payload.website.Count | Should -Be ($RequiredCount + 1)
        $Request.Payload.website.notes | Should -Be 'Updated notes'
        $Request.Payload.website.ContainsKey('tracking_mode') | Should -BeFalse
        $Request.Payload.website.ContainsKey('manual_ssl') | Should -BeFalse
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 1 -Exactly
    }

    It 'omits the new collection filter through <Command> on older versions' -ForEach @(
        @{ Command = 'Get-HuduWebsites' }
        @{ Command = 'Get-HuduDomains' }
    ) {
        $Request = & $Command -tracking_mode domain -Name 'example.com' -Slug 'example' -Search 'example'
        $Request.Method | Should -Be 'GET'
        $Request.Resource | Should -Be '/api/v1/websites'
        $Request.Params.ContainsKey('tracking_mode') | Should -BeFalse
        $Request.Params.name | Should -Be 'example.com'
        $Request.Params.slug | Should -Be 'example'
        $Request.Params.search | Should -Be 'example'
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 1 -Exactly
    }

    It 'creates a record with only required fields when all supplied optional fields are unsupported' {
        $Request = New-HuduDomain -Name 'example.com' -CompanyId 1 -TrackingMode domain -DisableUptime $false -ManualSSL $true
        $Request.Payload.website.Count | Should -Be 2
        $Request.Payload.website.name | Should -Be 'example.com'
        $Request.Payload.website.company_id | Should -Be 1
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 1 -Exactly
    }

    It 'returns without error or a request if <Command> has only unsupported changes' -ForEach @(
        @{ Command = 'Set-HuduWebsite' }
        @{ Command = 'Set-HuduDomain' }
    ) {
        & $Command -Id 42 -TrackingMode domain -DisableUptime $false -SSLCertificate '' | Should -BeNullOrEmpty
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 0 -Exactly
    }

    It 'allows unfiltered collection requests through <Command> on older versions' -ForEach @(
        @{ Command = 'Get-HuduWebsites' }
        @{ Command = 'Get-HuduDomains' }
    ) {
        $Request = & $Command -Search 'example.com'
        $Request.Params.search | Should -Be 'example.com'
        $Request.Params.ContainsKey('tracking_mode') | Should -BeFalse
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 1 -Exactly
    }

    It 'allows existing archive commands on older versions: <Command>' -ForEach @(
        @{ Command = 'Set-HuduWebsiteArchive' }
        @{ Command = 'Set-HuduDomainArchive' }
    ) {
        $Request = & $Command -Id 42 -Archive $false
        $Request.Payload.website.Count | Should -Be 1
        $Request.Payload.website.archived | Should -BeFalse
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 1 -Exactly
    }
}

Describe 'Website and domain request contracts' {
    BeforeEach {
        & (Get-Module HuduAPI) { $script:Version = [version]'2.51.0' }
        Mock Invoke-HuduRequest -ModuleName HuduAPI {
            param($Method, $Resource, $Params, $Body)
            [pscustomobject]@{
                Method = $Method
                Resource = $Resource
                Params = $Params
                Payload = if ($Body) { $Body | ConvertFrom-Json -AsHashtable } else { $null }
            }
        }
    }

    Context '<Command> collection filters' -ForEach @(
        @{ Command = 'Get-HuduWebsites' }
        @{ Command = 'Get-HuduDomains' }
    ) {
        It 'omits tracking_mode by default, including when called through the domain alias' {
            $Request = & $Command
            $Request.Method | Should -Be 'GET'
            $Request.Resource | Should -Be '/api/v1/websites'
            $Request.Params.ContainsKey('tracking_mode') | Should -BeFalse
            $Request.Params.ContainsKey('updated_at') | Should -BeFalse
            $Request.Params.Count | Should -Be 2
            $Request.Params.page | Should -Be 1
            $Request.Params.page_size | Should -Be 1000
        }

        It 'sends tracking mode <Mode> together with the existing filters' -ForEach @(
            @{ Mode = 'website'; Expected = 'website' }
            @{ Mode = 'domain'; Expected = 'domain' }
            @{ Mode = 'DOMAIN'; Expected = 'domain' }
        ) {
            $Request = & $Command -TrackingMode $Mode -Name 'example.com' -Slug 'example' -Search 'example' -UpdatedAfter ([datetime]'2026-12-01T00:00:00Z')
            $Request.Params.tracking_mode | Should -BeExactly $Expected
            $Request.Params.name | Should -Be 'example.com'
            $Request.Params.slug | Should -Be 'example'
            $Request.Params.search | Should -Be 'example'
            $Request.Params.updated_at | Should -Be '2026-12-01T00:00:00Z,'
        }

        It 'accepts the API parameter spelling' {
            (& $Command -tracking_mode website).Params.tracking_mode | Should -BeExactly 'website'
        }

        It 'rejects an invalid or empty tracking mode before sending a request' {
            { & $Command -TrackingMode both } | Should -Throw
            { & $Command -TrackingMode '' } | Should -Throw
            Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 0 -Exactly
        }

        It 'retrieves by ID and passes the new response fields through unchanged' {
            Mock Invoke-HuduRequest -ModuleName HuduAPI {
                [pscustomobject]@{
                    id = 42
                    tracking_mode = 'domain'
                    registrable_domain = 'example.com'
                    domain_id = 21
                    disable_uptime = $true
                    potentially_proxied = $false
                    cloudflare_details = [pscustomobject]@{ provider = 'Cloudflare' }
                }
            }
            $Result = & $Command -Id 42
            $Result.id | Should -Be 42
            $Result.tracking_mode | Should -Be 'domain'
            $Result.registrable_domain | Should -Be 'example.com'
            $Result.domain_id | Should -Be 21
            $Result.disable_uptime | Should -BeTrue
            $Result.potentially_proxied | Should -BeFalse
            $Result.cloudflare_details.provider | Should -Be 'Cloudflare'
            Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'GET' -and $Resource -eq '/api/v1/websites/42' -and -not $Params
            }
        }
    }

    It 'preserves tracking_mode on every page of a collection request' {
        Mock Invoke-HuduRequest -ModuleName HuduAPI {
            param($Method, $Resource, $Params)
            if ($Params.page -eq 1) {
                foreach ($Id in 1..1000) { [pscustomobject]@{ id = $Id; tracking_mode = 'domain' } }
            }
        }
        $Result = @(Get-HuduDomains -TrackingMode domain)
        $Result.Count | Should -Be 1000
        $Result[0].id | Should -Be 1
        $Result[-1].id | Should -Be 1000
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 2 -Exactly -ParameterFilter {
            $Method -eq 'GET' -and $Resource -eq '/api/v1/websites' -and $Params.tracking_mode -eq 'domain'
        }
    }

    Context '<Command> write payloads' -ForEach @(
        @{ Command = 'New-HuduWebsite'; RequiredArguments = @{ Name = 'example.com'; CompanyId = 1 }; Method = 'POST'; Resource = '/api/v1/websites'; RequiredCount = 2 }
        @{ Command = 'New-HuduDomain'; RequiredArguments = @{ Name = 'example.com'; CompanyId = 1 }; Method = 'POST'; Resource = '/api/v1/websites'; RequiredCount = 2 }
        @{ Command = 'Set-HuduWebsite'; RequiredArguments = @{ Id = 42 }; Method = 'PUT'; Resource = '/api/v1/websites/42'; RequiredCount = 0 }
        @{ Command = 'Set-HuduDomain'; RequiredArguments = @{ Id = 42 }; Method = 'PUT'; Resource = '/api/v1/websites/42'; RequiredCount = 0 }
    ) {
        It 'omits all unspecified fields without fetching or resending the current record' {
            $Request = & $Command @RequiredArguments -Notes 'Updated notes'
            $Request.Method | Should -Be $Method
            $Request.Resource | Should -Be $Resource
            $Request.Payload.Count | Should -Be 1
            $Request.Payload.website.Count | Should -Be ($RequiredCount + 1)
            $Request.Payload.website.notes | Should -Be 'Updated notes'
            $Request.Payload.website.ContainsKey('tracking_mode') | Should -BeFalse
            Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 1 -Exactly
            Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 0 -Exactly -ParameterFilter { $Method -eq 'GET' }
        }

        It 'sends all new options and preserves explicit boolean <Enabled>' -ForEach @(
            @{ Enabled = $true }
            @{ Enabled = $false }
        ) {
            $Options = @{
                TrackingMode = 'DOMAIN'
                DisableUptime = $Enabled
                ManualSSL = $Enabled
                SSLCertificate = "certificate line 1`ncertificate line 2"
                ManualWhois = $Enabled
                ManualDomainExpires = '2027-12-21'
                ManualRegistrar = 'Example Registrar'
                MuteDownAlerts = $Enabled
                MuteExpirationAlerts = $Enabled
                Archived = $Enabled
            }
            $Request = & $Command @RequiredArguments @Options
            $Website = $Request.Payload.website
            $Website.Count | Should -Be ($RequiredCount + 10)
            $Website.tracking_mode | Should -BeExactly 'domain'
            $Website.ssl_certificate | Should -BeExactly "certificate line 1`ncertificate line 2"
            $Website.manual_domain_expires | Should -BeExactly '2027-12-21'
            $Website.manual_registrar | Should -BeExactly 'Example Registrar'
            foreach ($Field in @('disable_uptime', 'manual_ssl', 'manual_whois', 'mute_down_alerts', 'mute_expiration_alerts', 'archived')) {
                $Website.ContainsKey($Field) | Should -BeTrue
                $Website[$Field] | Should -Be $Enabled
                $Website[$Field] | Should -BeOfType ([bool])
            }
        }

        It 'allows one false option without sending defaults for other new fields' {
            $Request = & $Command @RequiredArguments -DisableUptime $false
            $Request.Payload.website.Count | Should -Be ($RequiredCount + 1)
            $Request.Payload.website.ContainsKey('disable_uptime') | Should -BeTrue
            $Request.Payload.website.disable_uptime | Should -BeFalse
        }

        It 'preserves explicitly supplied empty manual values' {
            $Request = & $Command @RequiredArguments -SSLCertificate '' -ManualDomainExpires '' -ManualRegistrar ''
            $Request.Payload.website.Count | Should -Be ($RequiredCount + 3)
            foreach ($Field in @('ssl_certificate', 'manual_domain_expires', 'manual_registrar')) {
                $Request.Payload.website.ContainsKey($Field) | Should -BeTrue
                $Request.Payload.website[$Field] | Should -BeExactly ''
            }
        }

        It 'accepts the API spellings and existing monitoring parameter aliases' {
            $Options = @{
                tracking_mode = 'website'
                disable_uptime = $true
                manual_ssl = $true
                ssl_certificate = 'certificate'
                manual_whois = $true
                manual_domain_expires = '2027-12-21'
                manual_registrar = 'Registrar'
                mute_down_alerts = $false
                mute_expiration_alerts = $true
                enable_dmarc_tracking = 'true'
                enable_dkim = 'false'
                enable_spf_tracking = 'true'
            }
            $Request = & $Command @RequiredArguments @Options
            $Website = $Request.Payload.website
            $Website.Count | Should -Be ($RequiredCount + 12)
            $Website.tracking_mode | Should -BeExactly 'website'
            $Website.disable_uptime | Should -BeTrue
            $Website.manual_ssl | Should -BeTrue
            $Website.ssl_certificate | Should -Be 'certificate'
            $Website.manual_whois | Should -BeTrue
            $Website.manual_domain_expires | Should -Be '2027-12-21'
            $Website.manual_registrar | Should -Be 'Registrar'
            $Website.mute_down_alerts | Should -BeFalse
            $Website.mute_expiration_alerts | Should -BeTrue
            $Website.enable_dmarc_tracking | Should -Be 'true'
            $Website.enable_dkim_tracking | Should -Be 'false'
            $Website.enable_spf_tracking | Should -Be 'true'
        }

        It 'rejects an invalid tracking mode value before making a request' {
            { & $Command @RequiredArguments -TrackingMode both } | Should -Throw
            Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 0 -Exactly
        }

        It 'supports WhatIf without making a request' {
            & $Command @RequiredArguments -TrackingMode domain -WhatIf
            Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 0 -Exactly
        }
    }

    It 'preserves the original positional arguments and string boolean values on creation' {
        $Request = New-HuduWebsite 'https://example.com' 'Notes' 'false' 1 'false' 'true' 'false' 'true' 'false' 'true' 'example'
        $Website = $Request.Payload.website
        $Website.Count | Should -Be 11
        $Website.name | Should -Be 'https://example.com'
        $Website.company_id | Should -Be 1
        $Website.paused | Should -BeExactly 'false'
        $Website.disable_dns | Should -BeExactly 'false'
        $Website.disable_ssl | Should -BeExactly 'true'
        $Website.disable_whois | Should -BeExactly 'false'
        $Website.enable_dmarc_tracking | Should -BeExactly 'true'
        $Website.enable_dkim_tracking | Should -BeExactly 'false'
        $Website.enable_spf_tracking | Should -BeExactly 'true'
        $Website.slug | Should -Be 'example'
    }

    It 'preserves the original positional arguments on update' {
        $Request = Set-HuduWebsite 42 'https://example.com' 'Notes' 'false' 1 'false' 'true' 'false' 'true' 'false' 'true' 'example'
        $Request.Resource | Should -Be '/api/v1/websites/42'
        $Request.Payload.website.Count | Should -Be 11
        $Request.Payload.website.name | Should -Be 'https://example.com'
        $Request.Payload.website.company_id | Should -Be 1
        $Request.Payload.website.paused | Should -BeExactly 'false'
        $Request.Payload.website.slug | Should -Be 'example'
    }

    It 'creates a record with only the two required fields' {
        $Request = New-HuduWebsite -Name 'example.com' -CompanyId 1
        $Request.Payload.website.Count | Should -Be 2
        $Request.Payload.website.name | Should -Be 'example.com'
        $Request.Payload.website.company_id | Should -Be 1
    }

    It 'returns without a request when no update properties are supplied' {
        Set-HuduDomain -Id 42 -Verbose | Should -BeNullOrEmpty
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 0 -Exactly
    }

    Context '<Command> archive requests' -ForEach @(
        @{ Command = 'Set-HuduWebsiteArchive' }
        @{ Command = 'Set-HuduDomainArchive' }
    ) {
        It 'sends only the explicit archive state <Archived>' -ForEach @(
            @{ Archived = $true }
            @{ Archived = $false }
        ) {
            $Request = & $Command -Id 42 -Archive $Archived
            $Request.Method | Should -Be 'PUT'
            $Request.Resource | Should -Be '/api/v1/websites/42'
            $Request.Payload.Count | Should -Be 1
            $Request.Payload.website.Count | Should -Be 1
            $Request.Payload.website.archived | Should -Be $Archived
            $Request.Payload.website.archived | Should -BeOfType ([bool])
            Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 1 -Exactly
        }

        It 'makes no request under WhatIf' {
            & $Command -Id 42 -Archive $true -WhatIf
            Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 0 -Exactly
        }
    }

    Context '<Command> deletion' -ForEach @(
        @{ Command = 'Remove-HuduWebsite' }
        @{ Command = 'Remove-HuduDomain' }
    ) {
        It 'supports deletion by ID through the pipeline' {
            $Requests = @([pscustomobject]@{ id = 21 }, [pscustomobject]@{ id = 42 }) | & $Command -Confirm:$false
            $Requests.Count | Should -Be 2
            $Requests[0].Method | Should -Be 'DELETE'
            $Requests[0].Resource | Should -Be '/api/v1/websites/21'
            $Requests[1].Method | Should -Be 'DELETE'
            $Requests[1].Resource | Should -Be '/api/v1/websites/42'
            Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 2 -Exactly
        }

        It 'makes no request under WhatIf' {
            & $Command -Id 42 -WhatIf
            Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 0 -Exactly
        }
    }
}
