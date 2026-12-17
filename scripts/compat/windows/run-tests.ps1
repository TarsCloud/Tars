# Windows PowerShell 5.1. Run in a separate process so the caller's environment stays intact.
$ErrorActionPreference = 'Stop'
$arch = $env:PROCESSOR_ARCHITEW6432
if (!$arch) { $arch = $env:PROCESSOR_ARCHITECTURE }
if ($env:OS -ne 'Windows_NT' -or $arch -ne 'AMD64') { throw 'Native Windows x64 required' }

$base = Join-Path $PSScriptRoot 'tarscpp'
$exe = Join-Path $base 'unit-test.exe'
$plan = Get-Content -LiteralPath (Join-Path $base 'manifest.json') -Raw | ConvertFrom-Json
$run = Join-Path $PSScriptRoot ('results/' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + $PID)
[void][IO.Directory]::CreateDirectory($run)
$summary = Join-Path $run 'summary.log'
function Report([string]$line) {
    $line | Out-File -LiteralPath $summary -Append -Encoding utf8
    Write-Host $line
}
function Invoke-Unit([string]$dir, [string[]]$options, [int]$seconds) {
    $process = Start-Process -FilePath $exe -WorkingDirectory $dir -ArgumentList $options -NoNewWindow -PassThru `
        -RedirectStandardOutput (Join-Path $dir 'stdout.log') -RedirectStandardError (Join-Path $dir 'stderr.log')
    [void]$process.Handle
    if (!$process.WaitForExit($seconds * 1000)) {
        $process.Kill()
        $process.WaitForExit()
        throw "Timeout after $seconds seconds"
    }
    $process.WaitForExit()
    if ($process.ExitCode -ne 0) { throw "Process exit $($process.ExitCode)" }
}
function Check-Names($expected, $actual) {
    if (!$actual -or $expected.Count -ne $actual.Count -or
        (Compare-Object -ReferenceObject @($expected) -DifferenceObject @($actual) -CaseSensitive)) {
        throw 'Test name or count mismatch'
    }
}
try {
    Report "TarsCpp $($plan.commit) Windows x64 $([Environment]::OSVersion.VersionString)"
    Report "Default load. Results in $run"
    Get-ChildItem Env: | Where-Object { $_.Name -like 'GTEST_*' -or $_.Name -eq 'TARS_TEST_RPC_COUNT' } |
        ForEach-Object { Remove-Item -LiteralPath ('Env:' + $_.Name) }
    foreach ($entry in $plan.hashes.PSObject.Properties) {
        $path = Join-Path $base $entry.Name
        if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $entry.Value) {
            throw "SHA256 mismatch for $path"
        }
    }
    $expected = @($plan.groups | ForEach-Object { $_.tests })
    if ($expected.Count -ne 392 -or @($expected | Sort-Object -Unique -CaseSensitive).Count -ne 392 -or
        @($expected -like 'HelloTest.*').Count -ne 114) { throw 'Invalid 392-test plan' }

    Copy-Item -LiteralPath (Join-Path $base 'unit-test') -Destination $run -Recurse
    Invoke-Unit $run @('--gtest_list_tests', '--gtest_color=no') 120
    $suite = ''
    $registered = @(foreach ($line in (Get-Content -LiteralPath (Join-Path $run 'stdout.log'))) {
        if ($line -match '^(\w+\.)\s*$') { $suite = $Matches[1] }
        elseif ($line -match '^  (\w+)\s*$') { $suite + $Matches[1] }
    })
    Check-Names $expected $registered
    Report 'Registry verified. 392 tests including 114 RPC.'
    $passed = 0
    $index = 0
    foreach ($group in $plan.groups) {
        $index++
        $id = $group.id
        if ($id -notmatch '^[a-zA-Z0-9_-]+$') { throw 'Invalid group name' }
        $dir = Join-Path $run $id
        [void][IO.Directory]::CreateDirectory($dir)
        Copy-Item -LiteralPath (Join-Path $base 'unit-test') -Destination $dir -Recurse
        $tests = @($group.tests)
        Report "[$index/$($plan.groups.Count)] $id ($($tests.Count) tests)"
        try {
            $filter = '--gtest_filter=' + ($tests -join ':')
            Invoke-Unit $dir @($filter, '--gtest_output=xml:result.xml', '--gtest_color=no') 1800
            [xml]$doc = Get-Content -LiteralPath (Join-Path $dir 'result.xml') -Raw -Encoding UTF8
            $root = $doc.DocumentElement
            if ($root.LocalName -ne 'testsuites' -or $root.GetAttribute('tests') -ne [string]$tests.Count -or
                $root.GetAttribute('failures') -ne '0' -or $root.GetAttribute('errors') -ne '0' -or
                $root.GetAttribute('disabled') -ne '0' -or
                $doc.SelectSingleNode("//failure|//error|//skipped|//property[@name='rpc_count']")) {
                throw 'Invalid test results or load override'
            }
            $actual = @(foreach ($case in $doc.SelectNodes('//testcase')) {
                if ($case.status -ne 'run' -or $case.result -ne 'completed') { throw 'Incomplete test' }
                $case.classname + '.' + $case.name
            })
            Check-Names $tests $actual
            $passed += $tests.Count
            Report "OK $id ($passed/392 verified)"
        } catch {
            Report "FAILED $id - $($_.Exception.Message)"
        }
    }
    if ($passed -ne 392) { throw "Only $passed/392 verified. See group logs." }
    Report 'PASS Windows x64 392/392 (114 RPC)'
} catch {
    Report "FAIL $($_.Exception.Message)"
    exit 1
}
exit 0
