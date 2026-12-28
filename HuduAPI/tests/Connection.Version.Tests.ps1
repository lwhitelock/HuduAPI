# Offline connection setup tests. All API calls are mocked.
BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '../HuduAPI.psd1') -Force -ErrorAction Stop
}

AfterAll {
    Remove-Module HuduAPI -Force -ErrorAction SilentlyContinue
}

Describe 'Connection setup caches script:Version' {
    BeforeEach {
        & (Get-Module HuduAPI) {
            Remove-Variable -Name Int_HuduAPIKey, Int_HuduBaseURL, Version -Scope Script -Force -ErrorAction SilentlyContinue
        }
        Mock Invoke-HuduRequest -ModuleName HuduAPI {
            [pscustomobject]@{ version = '2.51.0'; date = '2026-12-21' }
        }
    }

    It 'sets a typed script-level version when the API key is supplied first' {
        New-HuduAPIKey -ApiKey 'synthetic-key'
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 0 -Exactly

        New-HuduBaseURL -BaseURL 'https://hudu.example'
        $CachedVersion = & (Get-Module HuduAPI) { $script:Version }
        $CachedVersion | Should -BeOfType ([version])
        $CachedVersion | Should -Be ([version]'2.51.0')
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 1 -Exactly -ParameterFilter {
            $Resource -eq '/api/v1/api_info'
        }
    }

    It 'sets a typed script-level version when the base URL is supplied first' {
        New-HuduBaseURL -BaseURL 'https://hudu.example'
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 0 -Exactly

        New-HuduAPIKey -ApiKey 'synthetic-key'
        $CachedVersion = & (Get-Module HuduAPI) { $script:Version }
        $CachedVersion | Should -BeOfType ([version])
        $CachedVersion | Should -Be ([version]'2.51.0')
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 1 -Exactly -ParameterFilter {
            $Resource -eq '/api/v1/api_info'
        }
    }

    It 'refreshes the cached version when <Command> changes the connection' -ForEach @(
        @{ Command = 'New-HuduAPIKey'; Arguments = @{ ApiKey = 'replacement-key' } }
        @{ Command = 'New-HuduBaseURL'; Arguments = @{ BaseURL = 'https://other-hudu.example' } }
    ) {
        New-HuduBaseURL -BaseURL 'https://hudu.example'
        New-HuduAPIKey -ApiKey 'synthetic-key'
        Mock Invoke-HuduRequest -ModuleName HuduAPI {
            [pscustomobject]@{ version = '2.50.2'; date = '2026-12-21' }
        }

        & $Command @Arguments
        $CachedVersion = & (Get-Module HuduAPI) { $script:Version }
        $CachedVersion | Should -BeOfType ([version])
        $CachedVersion | Should -Be ([version]'2.50.2')
        Should -Invoke Invoke-HuduRequest -ModuleName HuduAPI -Times 2 -Exactly -ParameterFilter {
            $Resource -eq '/api/v1/api_info'
        }
    }
}
