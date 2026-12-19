# Deploy the stack (infra/cloudformation.yaml) and upload site/ to it.
#
#   .\scripts\deploy.ps1            # stack + site
#   .\scripts\deploy.ps1 -Site      # site only (the usual case after editing the page)
#   .\scripts\deploy.ps1 -DryRun    # print what would happen, run nothing
#
# Settings come from .env (see .env.example); an environment variable wins over .env.
# Uses whatever AWS credentials the CLI already has (AWS_PROFILE etc.).
param([switch]$Site, [switch]$DryRun)
$ErrorActionPreference = 'Stop'

$AppDir = Split-Path -Parent $PSScriptRoot
$EnvFile = Join-Path $AppDir '.env'

function Get-Setting([string]$Name, [string]$Default = '') {
    $v = [Environment]::GetEnvironmentVariable($Name)
    if (-not $v -and (Test-Path $EnvFile)) {
        $line = Get-Content $EnvFile | Where-Object { $_ -match "^\s*$Name\s*=" } | Select-Object -First 1
        if ($line) { $v = ($line -replace "^\s*$Name\s*=\s*", '').Trim().Trim('"').Trim("'") }
    }
    if ($v) { $v } else { $Default }
}
function Invoke-Aws { & aws @args; if ($LASTEXITCODE -ne 0) { throw "aws $($args[0]) $($args[1]) failed ($LASTEXITCODE)" } }

$Stack = Get-Setting 'STACK_NAME' 'rf-toroid'
$Region = Get-Setting 'AWS_REGION' 'us-east-1'
$Domain = Get-Setting 'CUSTOM_DOMAIN'
$Zone = Get-Setting 'HOSTED_ZONE_ID'
if (-not $Domain -or -not $Zone) { throw 'Set CUSTOM_DOMAIN and HOSTED_ZONE_ID (the PUBLIC Route 53 zone) in .env.' }

"Stack $Stack in ${Region}: $Domain (zone $Zone)"
if ($DryRun) { '(-DryRun: nothing was deployed)'; return }

if (-not $Site) {
    # First deploy waits on certificate validation and CloudFront: ~5-15 minutes.
    Invoke-Aws cloudformation deploy --region $Region --stack-name $Stack `
        --template-file (Join-Path $AppDir 'infra/cloudformation.yaml') `
        --no-fail-on-empty-changeset `
        --parameter-overrides "DomainName=$Domain" "HostedZoneId=$Zone"
}

function Get-Output([string]$Key) {
    (Invoke-Aws cloudformation describe-stacks --region $Region --stack-name $Stack `
        --query "Stacks[0].Outputs[?OutputKey=='$Key'].OutputValue" --output text).Trim()
}
$Bucket = Get-Output 'BucketName'
$Dist = Get-Output 'DistributionId'

# Short max-age plus an invalidation: a new version shows up right away,
# and repeat visits within five minutes come from the browser cache.
Invoke-Aws s3 sync (Join-Path $AppDir 'site') "s3://$Bucket/" --delete --region $Region `
    --exclude '.*' --exclude '*~' --cache-control 'public, max-age=300'
Invoke-Aws cloudfront create-invalidation --distribution-id $Dist --paths '/*' --query 'Invalidation.Id' --output text | Out-Null

"Deployed: $(Get-Output 'SiteUrl')"
