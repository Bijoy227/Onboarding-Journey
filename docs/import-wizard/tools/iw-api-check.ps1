# Starts the worktree API against caboodle_iw for a short check, then stops it.
# - Main DB and Hangfire storage both point at caboodle_iw (built in-process from appsettings; credentials never printed).
# - Ask Caboodle's read-only connections (user environment variables) are pointed at caboodle_iw as well.
# - Reports which database each of the API process's PostgreSQL connections uses.
# - The wizard's hourly cleanup job (P8a) is switched off, so the copy's Hangfire drops it: the local settings point at a real
#   S3 bucket. -CleanupJob leaves it on, to check that the API registers it; run once more without it to drop it again.
param(
    [string]$Worktree = 'D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard',
    [string]$Target = 'caboodle_iw',
    [int]$Port = 5199,
    [int]$StartupSeconds = 150,
    [switch]$CleanupJob
)
$ErrorActionPreference = 'Stop'
$bin = 'C:\Program Files\PostgreSQL\17\bin'
$scratch = $env:TEMP
$apiProject = Join-Path $Worktree 'caboodle\src\Hosts\API\API.csproj'
$appSettings = Join-Path $Worktree 'caboodle\src\Hosts\API\appsettings.Development.json'

$json = Get-Content -Raw $appSettings
$match = [regex]::Match($json, '"DatabaseSettings"\s*:\s*\{[^}]*?"ConnectionString"\s*:\s*"([^"]+)"', 'Singleline')
if (-not $match.Success) { throw 'DatabaseSettings:ConnectionString not found.' }
$source = $match.Groups[1].Value
if ($source -notmatch 'Server=(localhost|127\.0\.0\.1)') { throw 'Refusing: the configured host is not local.' }
$targetConnection = [regex]::Replace($source, 'Database=[^;]+', "Database=$Target")

$parts = @{}
foreach ($pair in $source.Split(';')) { $keyValue = $pair.Split('=', 2); if ($keyValue.Count -eq 2) { $parts[$keyValue[0].Trim().ToLower()] = $keyValue[1].Trim() } }
$env:PGHOST = $parts['server']; $env:PGPORT = $parts['port']; $env:PGUSER = $parts['user id']; $env:PGPASSWORD = $parts['password']

$env:ASPNETCORE_ENVIRONMENT = 'Development'
$env:ASPNETCORE_URLS = "http://localhost:$Port"
$env:DatabaseSettings__ConnectionString = $targetConnection
$env:HangfireSettings__Storage__ConnectionString = $targetConnection
# Ask Caboodle's read-only query connections come from user environment variables; point them at the copy too.
foreach ($name in @('IntelligenceSettings__ReadOnlyConnectionString', 'IntelligenceSettings__AdminReadOnlyConnectionString')) {
    $value = [Environment]::GetEnvironmentVariable($name)
    if ($value) { [Environment]::SetEnvironmentVariable($name, [regex]::Replace($value, 'Database=[^;]+', "Database=$Target"), 'Process') }
}
# Hangfire queues can't be emptied from config (the .NET 6 binder appends to the built-in "default" queue), so the
# recurring jobs run against the copy. All of them are database-only, except the wizard's cleanup job, kept off here.
$env:ImportWizardSettings__CleanupEnabled = if ($CleanupJob) { 'true' } else { 'false' }

$log = Join-Path $scratch 'iw-api-check.log'
$process = Start-Process dotnet -ArgumentList @('run', '--no-build', '--no-launch-profile', '--project', "`"$apiProject`"") -WorkingDirectory (Split-Path $apiProject) `
    -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -WindowStyle Hidden
Write-Host "Started dotnet run (pid $($process.Id)) on port $Port against $Target"

try {
    $deadline = (Get-Date).AddSeconds($StartupSeconds)
    $listening = $false
    while ((Get-Date) -lt $deadline -and -not $process.HasExited) {
        if ((Get-Content $log -ErrorAction SilentlyContinue | Select-String 'Now listening on' -Quiet)) { $listening = $true; break }
        Start-Sleep -Seconds 3
    }
    Write-Host "Listening: $listening (exited early: $($process.HasExited))"

    $processIds = @($process.Id) + @(Get-CimInstance Win32_Process | Where-Object { $_.ParentProcessId -eq $process.Id } | ForEach-Object { $_.ProcessId })
    $localPorts = @(Get-NetTCPConnection -RemotePort 5432 -State Established -ErrorAction SilentlyContinue |
        Where-Object { $processIds -contains $_.OwningProcess } | ForEach-Object { $_.LocalPort })
    if ($localPorts.Count -eq 0) {
        Write-Host 'No open PostgreSQL connections from the API process right now.'
    } else {
        $portList = ($localPorts | Sort-Object -Unique) -join ','
        $databases = & "$bin\psql.exe" -d postgres -tAc "select datname || ': ' || count(*) from pg_stat_activity where client_port in ($portList) group by datname"
        Write-Host "API connections by database:"; $databases | ForEach-Object { Write-Host "  $_" }
    }
    Write-Host "caboodle_iw migrations: $(& "$bin\psql.exe" -d $Target -tAc 'select count(*) from "__EFMigrationsHistory"')"
    Start-Sleep -Seconds 5
    $registered = & "$bin\psql.exe" -d $Target -tAc "select count(*) from hangfire.set where key = 'recurring-jobs' and value = 'import-wizard-cleanup'"
    Write-Host "Import wizard cleanup job: switched $(if ($CleanupJob) { 'on' } else { 'off' }), registered in Hangfire: $(if ($registered -eq '1') { 'yes' } else { 'no' })"
    Write-Host '--- last log lines:'
    Get-Content $log -Tail 8 | ForEach-Object { Write-Host "  $_" }
    $errors = @(Get-Content "$log.err" -ErrorAction SilentlyContinue)
    if ($errors.Count -gt 0) { Write-Host "--- stderr ($($errors.Count) lines):"; $errors | Select-Object -First 10 | ForEach-Object { Write-Host "  $_" } }
}
finally {
    if (-not $process.HasExited) { & taskkill /PID $process.Id /T /F | Out-Null }
    Remove-Item Env:\ImportWizardSettings__CleanupEnabled -ErrorAction SilentlyContinue
    Write-Host 'API stopped.'
}
