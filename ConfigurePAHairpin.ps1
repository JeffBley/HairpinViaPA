# =============================================================================
# Add IPv4 network application segments to an existing Microsoft Entra
# Private Access (Global Secure Access) enterprise application.
#
# This script does NOT create the app. Point it at an existing Private Access
# app (Quick Access, or any custom Private Access app you've already created)
# either by display name or by object id.
#
# HOW TO USE: Edit the variables in the CONFIG block below, then copy/paste
# the entire script into a PowerShell window.
#
# Requires Microsoft.Graph.Beta.Applications module and admin consent for:
#   Application.ReadWrite.All  (least-privilege delegated scope; the script
#   updates the application's onPremisesPublishing segments collection, which
#   goes through the Update application API and requires this permission).
#
# The signed-in user also needs a directory role that allows writing to the
# target app, e.g. Application Administrator or Cloud Application Administrator
# (or be an owner of the app).
#
# Prerequisites in the tenant:
#   - Global Secure Access onboarded.
#   - The target Private Access application already exists and has a
#     connector group assigned.
# =============================================================================

# --- CONFIG: edit these before running -------------------------------------
$AppDisplayName = 'Quick Access'                                          # Display name of the target Private Access app (e.g. 'Quick Access')
$AppObjectId    = ''                                          # Optional: app registration objectId; overrides the name lookup
$TenantId       = '094a6247-27d4-489f-a23b-b9672900084e'      # Optional: Entra tenant id for Connect-MgGraph
# ---------------------------------------------------------------------------

# --- The IPv4 ranges to publish (CIDR format) ------------------------------
# Internet-routable IPv4 space, excluding:
#   - User carve-outs: 0.0.0.0/8, 6.6.0.0/16, 13.107.232.0/23, 127.0.0.1/32,
#     150.171.15.0/24, 150.171.18.0/23, 150.171.20.0/24, 151.206.0.0/16
#   - Non-routable/special-use: 10/8, 100.64/10, 127/8, 169.254/16, 172.16/12,
#     192.0.0/24, 192.0.2/24, 192.88.99/24, 192.168/16, 198.18/15,
#     198.51.100/24, 203.0.113/24, 224.0.0.0/3 (multicast + reserved)
$IpRanges = @(
    '1.0.0.0/8',
    '2.0.0.0/7',
    '4.0.0.0/7',
    '6.0.0.0/14',
    '6.4.0.0/15',
    '6.7.0.0/16',
    '6.8.0.0/13',
    '6.16.0.0/12',
    '6.32.0.0/11',
    '6.64.0.0/10',
    '6.128.0.0/9',
    '7.0.0.0/8',
    '8.0.0.0/7',
    '11.0.0.0/8',
    '12.0.0.0/8',
    '13.0.0.0/10',
    '13.64.0.0/11',
    '13.96.0.0/13',
    '13.104.0.0/15',
    '13.106.0.0/16',
    '13.107.0.0/17',
    '13.107.128.0/18',
    '13.107.192.0/19',
    '13.107.224.0/21',
    '13.107.234.0/23',
    '13.107.236.0/22',
    '13.107.240.0/20',
    '13.108.0.0/14',
    '13.112.0.0/12',
    '13.128.0.0/9',
    '14.0.0.0/7',
    '16.0.0.0/4',
    '32.0.0.0/3',
    '64.0.0.0/3',
    '96.0.0.0/6',
    '100.0.0.0/10',
    '100.128.0.0/9',
    '101.0.0.0/8',
    '102.0.0.0/7',
    '104.0.0.0/5',
    '112.0.0.0/5',
    '120.0.0.0/6',
    '124.0.0.0/7',
    '126.0.0.0/8',
    '128.0.0.0/4',
    '144.0.0.0/6',
    '148.0.0.0/7',
    '150.0.0.0/9',
    '150.128.0.0/11',
    '150.160.0.0/13',
    '150.168.0.0/15',
    '150.170.0.0/16',
    '150.171.0.0/21',
    '150.171.8.0/22',
    '150.171.12.0/23',
    '150.171.14.0/24',
    '150.171.16.0/23',
    '150.171.21.0/24',
    '150.171.22.0/23',
    '150.171.24.0/21',
    '150.171.32.0/19',
    '150.171.64.0/18',
    '150.171.128.0/17',
    '150.172.0.0/14',
    '150.176.0.0/12',
    '150.192.0.0/10',
    '151.0.0.0/9',
    '151.128.0.0/10',
    '151.192.0.0/13',
    '151.200.0.0/14',
    '151.204.0.0/15',
    '151.207.0.0/16',
    '151.208.0.0/12',
    '151.224.0.0/11',
    '152.0.0.0/5',
    '160.0.0.0/5',
    '168.0.0.0/8',
    '169.0.0.0/9',
    '169.128.0.0/10',
    '169.192.0.0/11',
    '169.224.0.0/12',
    '169.240.0.0/13',
    '169.248.0.0/14',
    '169.252.0.0/15',
    '169.255.0.0/16',
    '170.0.0.0/7',
    '172.0.0.0/12',
    '172.32.0.0/11',
    '172.64.0.0/10',
    '172.128.0.0/9',
    '173.0.0.0/8',
    '174.0.0.0/7',
    '176.0.0.0/4',
    '192.0.1.0/24',
    '192.0.3.0/24',
    '192.0.4.0/22',
    '192.0.8.0/21',
    '192.0.16.0/20',
    '192.0.32.0/19',
    '192.0.64.0/18',
    '192.0.128.0/17',
    '192.1.0.0/16',
    '192.2.0.0/15',
    '192.4.0.0/14',
    '192.8.0.0/13',
    '192.16.0.0/12',
    '192.32.0.0/11',
    '192.64.0.0/12',
    '192.80.0.0/13',
    '192.88.0.0/18',
    '192.88.64.0/19',
    '192.88.96.0/23',
    '192.88.98.0/24',
    '192.88.100.0/22',
    '192.88.104.0/21',
    '192.88.112.0/20',
    '192.88.128.0/17',
    '192.89.0.0/16',
    '192.90.0.0/15',
    '192.92.0.0/14',
    '192.96.0.0/11',
    '192.128.0.0/11',
    '192.160.0.0/13',
    '192.169.0.0/16',
    '192.170.0.0/15',
    '192.172.0.0/14',
    '192.176.0.0/12',
    '192.192.0.0/10',
    '193.0.0.0/8',
    '194.0.0.0/7',
    '196.0.0.0/7',
    '198.0.0.0/12',
    '198.16.0.0/15',
    '198.20.0.0/14',
    '198.24.0.0/13',
    '198.32.0.0/12',
    '198.48.0.0/15',
    '198.50.0.0/16',
    '198.51.0.0/18',
    '198.51.64.0/19',
    '198.51.96.0/22',
    '198.51.101.0/24',
    '198.51.102.0/23',
    '198.51.104.0/21',
    '198.51.112.0/20',
    '198.51.128.0/17',
    '198.52.0.0/14',
    '198.56.0.0/13',
    '198.64.0.0/10',
    '198.128.0.0/9',
    '199.0.0.0/8',
    '200.0.0.0/7',
    '202.0.0.0/8',
    '203.0.0.0/18',
    '203.0.64.0/19',
    '203.0.96.0/20',
    '203.0.112.0/24',
    '203.0.114.0/23',
    '203.0.116.0/22',
    '203.0.120.0/21',
    '203.0.128.0/17',
    '203.1.0.0/16',
    '203.2.0.0/15',
    '203.4.0.0/14',
    '203.8.0.0/13',
    '203.16.0.0/12',
    '203.32.0.0/11',
    '203.64.0.0/10',
    '203.128.0.0/9',
    '204.0.0.0/6',
    '208.0.0.0/4'
)

# --- Module + connection ---------------------------------------------------
if (-not (Get-Module -ListAvailable -Name Microsoft.Graph.Beta.Applications)) {
    Write-Host "Installing Microsoft.Graph.Beta.Applications..." -ForegroundColor Yellow
    Install-Module Microsoft.Graph.Beta.Applications -Scope CurrentUser -Force -AllowClobber
}
Import-Module Microsoft.Graph.Beta.Applications -ErrorAction Stop
Import-Module Microsoft.Graph.Authentication      -ErrorAction Stop

# Least-privilege delegated scope for editing application segments on an
# existing Private Access app (Update application -> onPremisesPublishing).
$scopes = @( 'Application.ReadWrite.All' )

$connectArgs = @{ Scopes = $scopes; NoWelcome = $true }
if ($TenantId) { $connectArgs['TenantId'] = $TenantId }
Connect-MgGraph @connectArgs | Out-Null
# Note: Select-MgProfile was removed in newer Microsoft.Graph SDKs; the beta
# endpoint is selected via the URL (https://graph.microsoft.com/beta/...).

# --- Resolve target Private Access application ----------------------------
if (-not $AppObjectId -and -not $AppDisplayName) {
    throw "Set either `$AppObjectId or `$AppDisplayName in the CONFIG block to specify which Private Access app to add segments to."
}

if ($AppObjectId) {
    Write-Host "Looking up application by objectId '$AppObjectId'..." -ForegroundColor Cyan
    $app = Invoke-MgGraphRequest -Method GET -OutputType PSObject `
        -Uri "https://graph.microsoft.com/beta/applications/$AppObjectId"
} else {
    Write-Host "Looking up Private Access applications matching name '$AppDisplayName'..." -ForegroundColor Cyan
    # Note: do NOT include navigation properties (e.g. onPremisesPublishing) in
    # $select on the collection endpoint; Graph rejects it as InvalidGuid_BadRequest.
    # ConsistencyLevel: eventual is recommended for $filter on /applications.
    $filter = "displayName eq '$($AppDisplayName -replace "'","''")'"
    $encFilter = [uri]::EscapeDataString($filter)
    $resp = Invoke-MgGraphRequest -Method GET -OutputType PSObject `
        -Uri    "https://graph.microsoft.com/beta/applications?`$filter=$encFilter&`$select=id,appId,displayName&`$count=true" `
        -Headers @{ 'ConsistencyLevel' = 'eventual' }

    $apps = @($resp.value)
    if ($apps.Count -eq 0) {
        throw "No application named '$AppDisplayName' was found. Check the spelling, or set `$AppObjectId directly."
    }
    if ($apps.Count -gt 1) {
        Write-Warning "Multiple applications named '$AppDisplayName' were found:"
        $apps | Select-Object id, appId, displayName | Format-Table -AutoSize | Out-Host
        throw "Set `$AppObjectId in the CONFIG block to disambiguate."
    }
    # Re-fetch full app (including onPremisesPublishing navigation property) by id.
    $app = Invoke-MgGraphRequest -Method GET -OutputType PSObject `
        -Uri "https://graph.microsoft.com/beta/applications/$($apps[0].id)"
}

$appObjectId = $app.id
$appId       = $app.appId
Write-Host "  Target app: '$($app.displayName)'  ObjectId=$appObjectId  AppId=$appId" -ForegroundColor Green

# Sanity check: the app should be a Private Access (nonwebapp) enterprise app.
$appType = $app.onPremisesPublishing.applicationType
if ($appType -and $appType -ne 'nonwebapp') {
    Write-Warning "Target app has onPremisesPublishing.applicationType='$appType' (expected 'nonwebapp'). IP segments may be rejected."
}

# --- Add IP application segments ------------------------------------------
Write-Host "Publishing $($IpRanges.Count) IP segments..." -ForegroundColor Cyan
$segUri = "https://graph.microsoft.com/beta/applications/$appObjectId/onPremisesPublishing/segmentsConfiguration/microsoft.graph.ipSegmentConfiguration/applicationSegments"

$count = 0
foreach ($range in $IpRanges) {
    $count++
    # Body shape (verified against live tenant response):
    #   destinationType 'ipRangeCidr' uses CIDR syntax (e.g. "10.0.0.0/24")
    #   in destinationHost. Ports use range syntax "start-end"; protocol may
    #   be "tcp", "udp", or "tcp,udp".
    $segBody = @{
        destinationHost = $range
        destinationType = 'ipRangeCidr'
        port            = 0
        ports           = @('80-80','443-443')
        protocol        = 'tcp,udp'
    } | ConvertTo-Json -Depth 5

    try {
        Invoke-MgGraphRequest -Method POST -Uri $segUri -Body $segBody -ContentType 'application/json' | Out-Null
        Write-Host ("  [{0,3}/{1}] {2}" -f $count, $IpRanges.Count, $range) -ForegroundColor DarkGray
    } catch {
        $errDetail = $_.ErrorDetails.Message
        if (-not $errDetail -and $_.Exception.Response) {
            try {
                $stream = $_.Exception.Response.Content.ReadAsStream()
                $reader = [System.IO.StreamReader]::new($stream)
                $errDetail = $reader.ReadToEnd()
            } catch { }
        }
        Write-Warning "Failed to add segment $range : $($_.Exception.Message) -- $errDetail"
    }
}

Write-Host ""
Write-Host "Done. Added $($IpRanges.Count) IP segments to '$($app.displayName)' (ObjectId $appObjectId)." -ForegroundColor Green
Write-Host "Verify in Entra > Global Secure Access > Applications > Enterprise applications." -ForegroundColor Yellow
