param([string]$ModulePath = (Join-Path $PSScriptRoot '../HuduAPI.psd1'))

BeforeAll {
    if (-not ('HuduAPI.Tests.LoopbackServer' -as [type])) {
        Add-Type -Path (Join-Path $PSScriptRoot 'fixtures/LoopbackServer.cs') -ErrorAction Stop
    }
    $script:moduleUnderTest = (Resolve-Path -LiteralPath $ModulePath).Path
    Import-Module $script:moduleUnderTest -Force -ErrorAction Stop
    # ModuleBuilder keeps this helper private in built/Gallery modules.
    # Use a differently named test adapter so feature-detection code still sees the real exports.
    function Invoke-ModuleHuduRequest {
        [CmdletBinding()]
        param([string]$Method = 'GET', [string]$Resource, [hashtable]$Params = @{}, [string]$Body, [hashtable]$Form)
        & (Get-Module HuduAPI) {
            param($Arguments)
            Invoke-HuduRequest @Arguments
        } $PSBoundParameters
    }
}
AfterAll { Remove-Module HuduAPI -Force -ErrorAction SilentlyContinue }

Describe 'Module request entry point' -Tag Offline {
    It 'keeps the request helper callable in module scope while keeping cookie cleanup private' {
        $module = Get-Module HuduAPI
        $module.ExportedCommands.ContainsKey('Clear-HuduRequestCookies') | Should -BeFalse
        (& $module { Get-Command Invoke-HuduRequest -ErrorAction Stop }).CommandType | Should -Be 'Function'
    }
}

Describe 'Existing request contracts over real HTTP' -Tag Offline {
    BeforeEach {
        $script:server = [HuduAPI.Tests.LoopbackServer]::new()
        $script:otherServer = $null
        $script:logs = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $script:logs | Out-Null
        & (Get-Module HuduAPI) {
            param($url, $logs)
            $script:Int_HuduWebSession = $null
            $script:Int_HuduCustomHeaders = $null
            $script:Int_HuduBaseURL = $url
            $script:Int_HuduAPIKey = ConvertTo-SecureString 'key-A' -AsPlainText -Force
            $script:SKIP_HAPI_ERROR_RETRY = $false
            $script:SKIP_HAPI_POST_RETRY = $false
            $script:HAPI_ERROR_MODE = $null
            $script:HAPI_RETRY_DELAY_SECONDS = 0
            $script:HAPI_RATE_LIMIT_WINDOW_SECONDS = $null
            $script:HAPI_ERRORS_DIRECTORY = $logs
        } $script:server.BaseUrl $script:logs
        Mock Start-Sleep -ModuleName HuduAPI {}
        Mock Write-Host -ModuleName HuduAPI {}
    }
    AfterEach {
        $script:server.Dispose()
        if ($script:otherServer) { $script:otherServer.Dispose() }
    }

    It 'preserves query encoding and API authentication' {
        $result = Invoke-ModuleHuduRequest -Resource '/api/v1/assets' -Params @{ search = 'a+b & café/雪'; page = 2; archived = 'false' } -ErrorAction Stop
        $query = [Web.HttpUtility]::ParseQueryString($result.query)
        $query['search'] | Should -Be 'a+b & café/雪'
        $query['page'] | Should -Be '2'
        $query['archived'] | Should -Be 'false'
        $result.headers.'x-api-key' | Should -Be 'key-A'
    }

    It 'preserves <Method> JSON request bytes' -ForEach @(
        @{ Method = 'POST' }; @{ Method = 'PUT' }; @{ Method = 'PATCH' }; @{ Method = 'DELETE' }
    ) {
        Invoke-ModuleHuduRequest -Resource '/warmup' | Out-Null
        $body = '{"name":"café 雪","enabled":false,"count":0,"notes":null}'
        $result = Invoke-ModuleHuduRequest -Method $Method -Resource '/api/v1/assets/42' -Body $body -ErrorAction Stop
        $result.method | Should -Be $Method
        $result.body | Should -Be $body
        $result.headers.'Content-Type' | Should -Be 'application/json; charset=utf-8'
    }

    It 'discards response cookies between calls' {
        $script:server.Enqueue(200, $null, 'session=old; Path=/; HttpOnly')
        $first = Invoke-ModuleHuduRequest -Resource '/first' -ErrorAction Stop
        $second = Invoke-ModuleHuduRequest -Resource '/second' -ErrorAction Stop
        $second.headers.PSObject.Properties.Name | Should -Not -Contain 'Cookie'
    }

    It 'preserves TCP connection reuse even when the server sets cookies' -Tag Performance -Skip:($PSVersionTable.PSVersion -lt [version]'7.4') {
        $script:server.Enqueue(200, $null, 'session=old; Path=/')
        $first = Invoke-ModuleHuduRequest -Resource '/first' -ErrorAction Stop
        $second = Invoke-ModuleHuduRequest -Resource '/second' -ErrorAction Stop
        $second.clientPort | Should -Be $first.clientPort
    }

    It 'discards cookies whose paths do not match the next request' {
        $script:server.Enqueue(200, $null, 'session=hidden; Path=/hidden')
        Invoke-ModuleHuduRequest -Resource '/first' | Out-Null
        Invoke-ModuleHuduRequest -Resource '/elsewhere' | Out-Null
        $result = Invoke-ModuleHuduRequest -Resource '/hidden/final' -ErrorAction Stop
        $result.headers.PSObject.Properties.Name | Should -Not -Contain 'Cookie'
    }

    It 'discards response cookies before a retry of HTTP <Status>' -ForEach @(@{ Status = 500 }; @{ Status = 429 }) {
        $script:server.Enqueue($Status, '{"error":"temporary failure"}', 'session=failed; Path=/')
        $result = Invoke-ModuleHuduRequest -Resource '/retry' -ErrorAction Stop
        $result.headers.PSObject.Properties.Name | Should -Not -Contain 'Cookie'
        $script:server.Requests.Count | Should -Be 2
        Should -Invoke Start-Sleep -ModuleName HuduAPI -Times 1 -Exactly
    }

    It 'retains normal cookie behavior inside one redirect chain' {
        $script:server.Enqueue(302, $null, 'session=redirect; Path=/', $false, ($script:server.BaseUrl + '/final'))
        (Invoke-ModuleHuduRequest -Resource '/redirect' -ErrorAction Stop).headers.Cookie | Should -Be 'session=redirect'
        (Invoke-ModuleHuduRequest -Resource '/next' -ErrorAction Stop).headers.PSObject.Properties.Name | Should -Not -Contain 'Cookie'
    }

    It 'clears cookies when rotating credentials through the public API' {
        $script:server.Enqueue(200, $null, 'session=identity-A; Path=/')
        Invoke-ModuleHuduRequest -Resource '/first' | Out-Null
        $script:server.Enqueue(200, '{"version":"2.46.0"}')
        New-HuduAPIKey 'key-B'
        $result = Invoke-ModuleHuduRequest -Resource '/second' -ErrorAction Stop
        $result.headers.'x-api-key' | Should -Be 'key-B'
        $result.headers.PSObject.Properties.Name | Should -Not -Contain 'Cookie'
        $script:server.Requests[1].Headers.ContainsKey('Cookie') | Should -BeFalse
    }

    It 'keeps cookies and credentials isolated after a base-URL change on the same hostname' {
        $script:server.Enqueue(200, $null, 'session=instance-A; Path=/')
        Invoke-ModuleHuduRequest -Resource '/first' | Out-Null
        $script:otherServer = [HuduAPI.Tests.LoopbackServer]::new()
        # Public URL setup enforces HTTPS; change only the URL for this loopback HTTP fixture.
        & (Get-Module HuduAPI) { param($url) $script:Int_HuduBaseURL = $url } $script:otherServer.BaseUrl
        $script:otherServer.Enqueue(200, '{"version":"2.46.0"}')
        New-HuduAPIKey 'key-B'
        $result = Invoke-ModuleHuduRequest -Resource '/second' -ErrorAction Stop
        $result.headers.'x-api-key' | Should -Be 'key-B'
        $result.headers.PSObject.Properties.Name | Should -Not -Contain 'Cookie'
        $script:otherServer.Requests.Count | Should -Be 2
        $script:server.Requests.Count | Should -Be 1
    }

    It 'removes a custom <Header> value on subsequent requests' -ForEach @(
        @{ Header = 'User-Agent'; Value = 'migration-agent'; DefaultPattern = 'PowerShell' }
        @{ Header = 'CF-Access-Client-Secret'; Value = 'synthetic-secret'; DefaultPattern = $null }
        @{ Header = 'Authorization'; Value = 'Bearer synthetic'; DefaultPattern = $null }
        @{ Header = 'Cookie'; Value = 'explicit=synthetic'; DefaultPattern = $null }
        @{ Header = 'Content-Language'; Value = 'fr'; DefaultPattern = $null }
    ) {
        New-HuduCustomHeaders -Headers @{ $Header = $Value }
        (Invoke-ModuleHuduRequest -Resource '/first').headers.$Header | Should -Be $Value
        Remove-HuduCustomHeaders -Confirm:$false
        $result = Invoke-ModuleHuduRequest -Resource '/second' -ErrorAction Stop
        if ($DefaultPattern) { $result.headers.$Header | Should -Match $DefaultPattern }
        else { $result.headers.PSObject.Properties.Name | Should -Not -Contain $Header }
    }

    It 'preserves pagination boundaries and result ordering' {
        $script:server.Enqueue(200, '{"companies":[{"id":1},{"id":2}]}')
        $script:server.Enqueue(200, '{"companies":[]}')
        $result = @(& (Get-Module HuduAPI) {
            Invoke-HuduRequestPaginated -HuduRequest @{ Resource = '/api/v1/companies'; Params = @{} } -Property companies -PageSize 2
        })
        $result.id | Should -Be @(1,2)
        $script:server.Requests[0].Query | Should -Be '?page=1&page_size=2'
        $script:server.Requests[1].Query | Should -Be '?page=2&page_size=2'
    }

    It 'retrieves password shares beyond the first full page using the default page size' {
        $shares = @(1..1000 | ForEach-Object { @{ id = $_ } })
        $script:server.Enqueue(200, (@{ shares = $shares } | ConvertTo-Json -Depth 3 -Compress))
        $script:server.Enqueue(200, '{"shares":[{"id":1001}]}')

        $result = @(Get-HuduPasswordShares -AssetPasswordId 42 -ErrorAction Stop)

        $result.id | Should -Be @(1..1001)
        $script:server.Requests.Count | Should -Be 2
        $script:server.Requests[0].Path | Should -Be '/api/v1/asset_passwords/42/shares'
        $script:server.Requests[0].Query | Should -Be '?page=1&page_size=1000'
        $script:server.Requests[1].Query | Should -Be '?page=2&page_size=1000'
    }

    It 'retries multipart uploads and then handles JSON normally' {
        $file = Join-Path $TestDrive 'attachment.txt'
        [IO.File]::WriteAllText($file, 'attachment café 雪', [Text.UTF8Encoding]::new($false))
        $script:server.Enqueue(500, '{"error":"temporary failure"}')
        $result = New-HuduUpload -FilePath $file -RecordId 42 -RecordType Asset -Confirm:$false -ErrorAction Stop
        $result.headers.'Content-Type' | Should -Match '^multipart/form-data; boundary='
        foreach ($request in $script:server.Requests) { $request.Body | Should -Match 'attachment café 雪' }
        $json = Invoke-ModuleHuduRequest -Method PUT -Resource '/json' -Body '{"ok":true}' -ErrorAction Stop
        $json.body | Should -Be '{"ok":true}'
        $json.headers.'Content-Type' | Should -Be 'application/json; charset=utf-8'
    }

    It 'returns null for 404 without retrying' {
        $script:server.Enqueue(404, '{"error":"missing"}')
        Invoke-ModuleHuduRequest -Resource '/missing' -ErrorAction Stop | Should -BeNullOrEmpty
        $script:server.Requests.Count | Should -Be 1
    }

    It 'returns null after exhausted retries under ErrorAction Stop' {
        $script:server.Enqueue(500, '{"error":"failure"}')
        $script:server.Enqueue(500, '{"error":"failure"}')
        Invoke-ModuleHuduRequest -Resource '/failure' -ErrorAction Stop | Should -BeNullOrEmpty
        $script:server.Requests.Count | Should -Be 2
    }

    It 'continues migration requests with caller and module Stop preferences under the default policy' {
        $script:server.Enqueue(500, '{"error":"first failure"}')
        $script:server.Enqueue(500, '{"error":"final failure"}')
        $script:server.Enqueue(200, '{"company":{"id":43}}')
        $ErrorActionPreference = 'Stop'

        $output = @(& (Get-Module HuduAPI) {
            $ErrorActionPreference = 'Stop'
            Get-HuduCompanies -Id 42 -ErrorAction Stop
            Get-HuduCompanies -Id 43 -ErrorAction Stop
        } 2>&1)

        $requestErrors = @($output | Where-Object { $_ -is [Management.Automation.ErrorRecord] })
        $requestErrors.Count | Should -Be 1
        [int]$requestErrors[0].Exception.Response.StatusCode | Should -Be 500
        $requestErrors[0].ErrorDetails.Message | Should -Match 'final failure'
        ($output | Where-Object { $_ -isnot [Management.Automation.ErrorRecord] }).id | Should -Be 43
        $ErrorActionPreference | Should -Be 'Stop'
        $script:server.Requests.Count | Should -Be 3
    }

    It 'prints the HTTP response body without enabling disk logging' {
        & (Get-Module HuduAPI) { $script:HAPI_ERRORS_DIRECTORY = $null }
        $script:server.Enqueue(422, '{"error":"first validation failure"}')
        $script:server.Enqueue(422, '{"error":"final validation failure"}')
        Invoke-ModuleHuduRequest -Resource '/invalid' -ErrorAction Stop | Should -BeNullOrEmpty
        Should -Invoke Write-Host -ModuleName HuduAPI -Times 1 -Exactly -ParameterFilter { $Object -match 'first validation failure' }
        Should -Invoke Write-Host -ModuleName HuduAPI -Times 1 -Exactly -ParameterFilter { $Object -match 'final validation failure' }
        @(Get-ChildItem $script:logs -Filter '*.log').Count | Should -Be 0
    }

    It 'preserves the final HTTP status and body when throwing after retries' {
        Set-HapiErrorsDirectory -Path $script:logs -SkipRetry $true | Out-Null
        Set-HapiErrorsDirectory -SkipRetry $false -ErrorMode Throw | Out-Null
        $script:server.Enqueue(500, '{"error":"temporary failure"}')
        $script:server.Enqueue(422, '{"error":"final validation failure"}')
        $caught = $null
        try { Invoke-ModuleHuduRequest -Resource '/invalid' -ErrorAction SilentlyContinue }
        catch { $caught = $_ }
        $caught | Should -Not -BeNullOrEmpty
        [int]$caught.Exception.Response.StatusCode | Should -Be 422
        $caught.ErrorDetails.Message | Should -Match 'final validation failure'
        $script:server.Requests.Count | Should -Be 2
        @(Get-ChildItem $script:logs -Filter '*.log').Count | Should -Be 2
    }

    It 'suppresses diagnostics while retaining retries in Silent mode through a public command' {
        Set-HuduRequestOption -ErrorMode Silent | Out-Null
        $script:server.Enqueue(500, '{"error":"first failure"}')
        $script:server.Enqueue(500, '{"error":"final failure"}')
        @(Get-HuduCompanies -Id 42 -ErrorAction Stop 2>&1) | Should -BeNullOrEmpty
        $script:server.Requests.Count | Should -Be 2
        Should -Invoke Write-Host -ModuleName HuduAPI -Times 0 -Exactly
        @(Get-ChildItem $script:logs -Filter '*.log').Count | Should -Be 0
    }

    It 'suppresses even explicitly configured Throw for a skipped POST through the public API' {
        Set-HapiErrorsDirectory -Path $script:logs -SkipRetry $true -ErrorMode Throw | Out-Null
        $script:server.Enqueue(422, '{"error":"duplicate relation"}')
        @(New-HuduRelation -FromableType Asset -FromableID 10 -ToableType Asset -ToableID 20 -ErrorAction Stop 2>&1) | Should -BeNullOrEmpty
        $script:server.Requests.Count | Should -Be 1
        Should -Invoke Write-Host -ModuleName HuduAPI -Times 0 -Exactly
        @(Get-ChildItem $script:logs -Filter '*.log').Count | Should -Be 0
    }

    It 'quietly skips duplicate relations then restores logged retries using an existing migration pattern' {
        Set-HuduRequestOption -ErrorMode Throw | Out-Null
        Set-HapiErrorsDirectory -Path $script:logs -skipRetry $true | Out-Null
        $script:server.Enqueue(422, '{"error":"Validation failed","details":["Fromable Can\u0027t create duplicate relations"]}')
        New-HuduRelation -FromableType Asset -FromableID 10 -ToableType Asset -ToableID 20 -ErrorAction Stop | Should -BeNullOrEmpty
        Set-HapiErrorsDirectory -skipRetry $false | Out-Null
        & (Get-Module HuduAPI) { $script:SKIP_HAPI_ERROR_RETRY } | Should -BeFalse
        @(Get-ChildItem $script:logs -Filter '*.log').Count | Should -Be 0
        Should -Invoke Write-Host -ModuleName HuduAPI -Times 0 -Exactly
        $script:server.Requests.Count | Should -Be 1

        (Set-HuduRequestOption).ErrorMode | Should -Be 'Continue'
        $script:server.Enqueue(500, '{"error":"first migration failure"}')
        $script:server.Enqueue(500, '{"error":"final migration failure"}')
        $output = @(Get-HuduCompanies -Id 42 -ErrorAction Stop 2>&1)
        $requestErrors = @($output | Where-Object { $_ -is [Management.Automation.ErrorRecord] })
        $requestErrors.Count | Should -Be 1
        $requestErrors[0].ErrorDetails.Message | Should -Match 'final migration failure'
        $script:server.Requests.Count | Should -Be 3
        @(Get-ChildItem $script:logs -Filter '*.log').Count | Should -Be 2
        Should -Invoke Write-Host -ModuleName HuduAPI -Times 1 -Exactly -ParameterFilter { $Object -match 'first migration failure' }
        Should -Invoke Write-Host -ModuleName HuduAPI -Times 1 -Exactly -ParameterFilter { $Object -match 'final migration failure' }
    }

    It 'reconnects after the server closes a connection' {
        $script:server.Enqueue(200, $null, $null, $true)
        (Invoke-ModuleHuduRequest -Resource '/first').path | Should -Be '/first'
        (Invoke-ModuleHuduRequest -Resource '/second').path | Should -Be '/second'
    }

    It 'keeps concurrent migration processes isolated on the same hostname' {
        $script:otherServer = [HuduAPI.Tests.LoopbackServer]::new()
        $script:server.Enqueue(200, $null, 'migration=A; Path=/')
        $script:otherServer.Enqueue(200, $null, 'migration=B; Path=/')
        $worker = {
            param($modulePath, $url, $tag)
            Import-Module $modulePath -Force -ErrorAction Stop
            & (Get-Module HuduAPI) {
                param($url, $tag)
                $script:Int_HuduBaseURL = $url
                $script:Int_HuduAPIKey = ConvertTo-SecureString ('key-' + $tag) -AsPlainText -Force
                foreach ($sequence in 1..10) {
                    $body = @{ migration = $tag; sequence = $sequence } | ConvertTo-Json -Compress
                    Invoke-HuduRequest -Method POST -Resource ('/migration/' + $tag) -Body $body -ErrorAction Stop | Out-Null
                }
            } $url $tag
            $PID
        }
        $jobs = @()
        try {
            $jobs += Start-Job -ScriptBlock $worker -ArgumentList $script:moduleUnderTest,$script:server.BaseUrl,'A'
            $jobs += Start-Job -ScriptBlock $worker -ArgumentList $script:moduleUnderTest,$script:otherServer.BaseUrl,'B'
            $jobs | Wait-Job -Timeout 30 | Out-Null
            @($jobs | Where-Object State -ne Completed).Count | Should -Be 0
            @($jobs | Receive-Job -ErrorAction Stop | Sort-Object -Unique).Count | Should -Be 2
            foreach ($pair in @(@{ Server = $script:server; Tag = 'A' }, @{ Server = $script:otherServer; Tag = 'B' })) {
                $pair.Server.Requests.Count | Should -Be 10
                foreach ($request in $pair.Server.Requests) {
                    $request.Path | Should -Be ('/migration/' + $pair.Tag)
                    $request.Headers['x-api-key'] | Should -Be ('key-' + $pair.Tag)
                    ($request.Body | ConvertFrom-Json).migration | Should -Be $pair.Tag
                    $request.Headers.ContainsKey('Cookie') | Should -BeFalse
                }
            }
        } finally {
            if ($jobs.Count) { $jobs | Stop-Job; $jobs | Remove-Job -Force }
        }
    }
}

Describe 'Unchanged community migration statements in module scope' -Tag Offline {
    BeforeAll {
        $script:communityRoot = Join-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) '../Community-Scripts'
        function Get-CommunityFunction {
            param($Path, $Name)
            $tokens = $null; $errors = $null
            $ast = [Management.Automation.Language.Parser]::ParseFile($Path, [ref]$tokens, [ref]$errors)
            $function = $ast.Find({ param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $Name }, $true)
            if (-not $function) { throw "Community function not found: $Name" }
            $function.Extent.Text
        }
    }
    BeforeEach {
        $script:server = [HuduAPI.Tests.LoopbackServer]::new()
        $logs = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $logs | Out-Null
        & (Get-Module HuduAPI) {
            param($url, $logs)
            $script:Int_HuduWebSession = $null
            $script:Int_HuduCustomHeaders = $null
            $script:Int_HuduBaseURL = $url
            $script:Int_HuduAPIKey = ConvertTo-SecureString 'synthetic-key' -AsPlainText -Force
            $script:SKIP_HAPI_ERROR_RETRY = $false
            $script:SKIP_HAPI_POST_RETRY = $false
            $script:HAPI_ERROR_MODE = $null
            $script:HAPI_RETRY_DELAY_SECONDS = 0
            $script:HAPI_ERRORS_DIRECTORY = $logs
        } $script:server.BaseUrl $logs
        Mock Start-Sleep -ModuleName HuduAPI {}
        Mock Write-Host -ModuleName HuduAPI {}
    }
    AfterEach { $script:server.Dispose() }

    It 'restores retry settings after an ITBoost duplicate relation under Stop' {
        $path = Join-Path $script:communityRoot 'Migrations/ITBoost-Hudu-Migration/jobs/passwords.ps1'
        if (-not (Test-Path $path)) { Set-ItResult -Skipped -Because 'Community-Scripts checkout is unavailable'; return }
        $tokens = $null; $errors = $null
        $ast = [Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors)
        $call = $ast.Find({ param($node) $node -is [Management.Automation.Language.CommandAst] -and
            $node.GetCommandName() -eq 'new-hudurelation' -and $node.Extent.Text.Contains('$othermatch.id') }, $true)
        $statements = @($call.Parent.Parent.Statements)
        $index = [array]::IndexOf($statements, $call.Parent)
        $snippet = [scriptblock]::Create(($statements[($index-1)..($index+1)].Extent.Text -join [Environment]::NewLine))
        $newpass = [pscustomobject]@{ id = 88 }; $othermatch = [pscustomobject]@{ id = 10 }
        $script:server.Enqueue(422, '{"error":"Validation failed","details":["Fromable Can\u0027t create duplicate relations"]}')
        $preference = $global:ErrorActionPreference
        try { $global:ErrorActionPreference = 'Stop'; . $snippet | Out-Null }
        finally { $global:ErrorActionPreference = $preference }
        & (Get-Module HuduAPI) { $script:SKIP_HAPI_ERROR_RETRY } | Should -BeFalse
        $script:server.Requests.Count | Should -Be 1
    }

    It 'preserves the layout transfer move/update fallback and fetches current asset data' {
        $path = Join-Path $script:communityRoot 'Migrations/Migrating-Assets-Between-Layouts/Start-HuduAssetLayoutTransfer.ps1'
        if (-not (Test-Path $path)) { Set-ItResult -Skipped -Because 'Community-Scripts checkout is unavailable'; return }
        $definition = Get-CommunityFunction $path 'Move-HuduAssetToNewLayout'
        $tokens = $null; $errors = $null
        $ast = [Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors)
        $call = $ast.Find({ param($node) $node -is [Management.Automation.Language.CommandAst] -and $node.GetCommandName() -eq 'Move-HuduAssetToNewLayout' }, $true)
        $statement = $call
        while ($statement -and $statement -isnot [Management.Automation.Language.TryStatementAst]) { $statement = $statement.Parent }
        $snippetText = $statement.Extent.Text
        $script:server.Enqueue(200, '{"assets":[{"id":42,"company_id":7,"asset_layout_id":3}]}')
        $script:server.Enqueue(500, '{"error":"move response failed"}')
        $script:server.Enqueue(500, '{"error":"move response failed"}')
        $script:server.Enqueue(200, '{"assets":[{"id":42,"company_id":9,"asset_layout_id":9,"fields":[]}]}')
        $script:server.Enqueue(200, '{"asset":{"id":42,"company_id":9,"asset_layout_id":9}}')
        $preference = $global:ErrorActionPreference
        try {
            $global:ErrorActionPreference = 'Stop'
            $result = & (Get-Module HuduAPI) {
                param($Definition, $SnippetText)
                . ([scriptblock]::Create($Definition))
                function Write-ErrorObjectsToFile { param($ErrorObject, $Name) throw "Migration caught an unexpected error: $ErrorObject" }
                $originalasset = [pscustomobject]@{ id = 42; name = 'Original' }
                $destassetlayout = [pscustomobject]@{ id = 9; name = 'Destination' }
                $newAssetRequest = @{ Id = 42; Name = 'Moved'; AssetLayoutId = 9; Fields = @(@{ new_field = 'value' }) }
                $totalcounts = @{ assetsmoved = 0; assetsMovedInPlace = 0; auxiliaryRelinkSkipped = 0; errored = 0 }
                . ([scriptblock]::Create($SnippetText)) | Out-Null
                [pscustomobject]$totalcounts
            } $definition $snippetText
        }
        finally { $global:ErrorActionPreference = $preference }
        $result.errored | Should -Be 0
        $result.assetsMovedInPlace | Should -Be 1
        $script:server.Requests.Count | Should -Be 5
        $script:server.Requests[4].Path | Should -Be '/api/v1/companies/9/assets/42'
    }

    It 'preserves the SharePoint request helper null result after exhausted retries' {
        $path = Join-Path $script:communityRoot 'Migrations/SharePoint-Hudu-Migration/jobs/Sync-SharePointDocumentsByCompanyTag.ps1'
        if (-not (Test-Path $path)) { Set-ItResult -Skipped -Because 'Community-Scripts checkout is unavailable'; return }
        $definition = Get-CommunityFunction $path 'Invoke-TaggedDocumentSyncHuduRequest'
        $script:server.Enqueue(500, '{"error":"server failure"}')
        $script:server.Enqueue(500, '{"error":"server failure"}')
        $preference = $global:ErrorActionPreference
        try {
            $global:ErrorActionPreference = 'Stop'
            & (Get-Module HuduAPI) {
                param($Definition)
                . ([scriptblock]::Create($Definition))
                Invoke-TaggedDocumentSyncHuduRequest -Method Put -Resource '/api/v1/articles/42' -Body '{"article":{"name":"Test"}}'
            } $definition | Should -BeNullOrEmpty
        } finally { $global:ErrorActionPreference = $preference }
        $script:server.Requests.Count | Should -Be 2
    }
}
