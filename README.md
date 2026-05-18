# Configure Private Access to hairpin Internet Traffic

Adds a curated set of IPv4 CIDR ranges as application segments to an
**existing** Microsoft Entra **Private Access** (Global Secure Access)
enterprise application (e.g. *Quick Access*, or any custom Private Access app
you've already created). The intent is to "hairpin" general internet traffic
through GSA while excluding IP ranges needed for GSA client connectivity and other non-internet-routable IP ranges.

> The script does **not** create the app or assign a connector group. Create
> the Private Access app and bind it to a connector group first (in the Entra
> portal or via a separate workflow), then point this script at it.

## Prerequisites

- Microsoft Entra tenant with Global Secure Access onboarded.
- An existing Private Access enterprise application that already has a
  connector group assigned.
- An identity that can consent to and use the required Graph scope:
  - `Application.ReadWrite.All` 
- The signed-in user also needs a directory role that allows writing to the
  target app — typically **Application Administrator** or be an **owner** of the app.

## Configuration

Edit the variables in the `CONFIG` block at the top of the script. The script targets an **existing** Private Access app — you must supply either its display name or its object id.

| Variable | Purpose |
|---|---|
| `$AppDisplayName` | Display name of the target Private Access app (e.g. `'Quick Access'`). Resolved via `GET /beta/applications?$filter=displayName eq '...'`. The lookup throws if zero or more than one match is returned. |
| `$AppObjectId` | Optional object id of the App Registration (not Enterprise App). If set, it overrides `$AppDisplayName` and skips the name lookup. Use this to disambiguate when multiple apps share a name. |
| `$TenantId` | Optional tenant id passed to `Connect-MgGraph`. |

At least one of `$AppDisplayName` or `$AppObjectId` must be set.

## How to run

Copy/paste the whole script into a PowerShell window, or save and run as a local `.ps1` file.

You'll be prompted to sign in and consent to the listed scopes on first run.

## The `$IpRanges` list

The list contains **171 CIDR blocks** that together cover all IPv4 address space *except* the exclusions below. This should cover all internet traffic except those which are either A. require exclusion for proper functioning of GSA client connectivity or B. IP ranges which are designed to be internet-routable.

### Exclusions

| Type | CIDR | Reason |
|---|---|---|
| Microsoft service | `6.6.0.0/16` | GSA synthetic IPs |
| Microsoft service | `13.107.232.0/23` | Microsoft service IPs |
| Microsoft service | `150.171.15.0/24` | Microsoft service IPs |
| Microsoft service | `150.171.18.0/23` | Microsoft service IPs |
| Microsoft service | `150.171.20.0/24` | Microsoft service IPs |
| Microsoft service | `151.206.0.0/16` | Microsoft service IPs |
| Reserved | `0.0.0.0/8` | "This network" (RFC 1122) |
| Loopback | `127.0.0.0/8` | Loopback (RFC 1122) — never leaves the host |
| Link-local | `169.254.0.0/16` | APIPA + Azure IMDS (`169.254.169.254`) |
| Private (RFC 1918) | `10.0.0.0/8` | Class A private network |
| Private (RFC 1918) | `172.16.0.0/12` | Class B private network |
| Private (RFC 1918) | `192.168.0.0/16` | Class C private network |
| CGNAT (RFC 6598) | `100.64.0.0/10` | Carrier-grade NAT — ISP-internal |
| IETF protocol | `192.0.0.0/24` | IETF protocol assignments |
| TEST-NET | `192.0.2.0/24` | TEST-NET-1 (RFC 5737) |
| TEST-NET | `198.51.100.0/24` | TEST-NET-2 (RFC 5737) |
| TEST-NET | `203.0.113.0/24` | TEST-NET-3 (RFC 5737) |
| Deprecated | `192.88.99.0/24` | 6to4 relay anycast (RFC 7526) |
| Benchmarking | `198.18.0.0/15` | Network benchmarking (RFC 2544) |
| Multicast + Reserved | `224.0.0.0/3` | Multicast (224/4) + reserved/future use (240/4) including `255.255.255.255` |

## Re-running / cleanup

Re-running the script against the same app will **append duplicate segments**
— it does not detect or skip CIDRs that are already published. If you need to
re-run cleanly, remove the existing segments first (in the Entra portal under
*Global Secure Access > Applications > {your app} > Network access
properties*, or via
`DELETE /beta/applications/{id}/onPremisesPublishing/segmentsConfiguration/microsoft.graph.ipSegmentConfiguration/applicationSegments/{segmentId}`).

## List of included IP ranges 
```
    '1.0.0.0/8'
    '2.0.0.0/7'
    '4.0.0.0/7'
    '6.0.0.0/14'
    '6.4.0.0/15'
    '6.7.0.0/16'
    '6.8.0.0/13'
    '6.16.0.0/12'
    '6.32.0.0/11'
    '6.64.0.0/10'
    '6.128.0.0/9'
    '7.0.0.0/8'
    '8.0.0.0/7'
    '11.0.0.0/8'
    '12.0.0.0/8'
    '13.0.0.0/10'
    '13.64.0.0/11'
    '13.96.0.0/13'
    '13.104.0.0/15'
    '13.106.0.0/16'
    '13.107.0.0/17'
    '13.107.128.0/18'
    '13.107.192.0/19'
    '13.107.224.0/21'
    '13.107.234.0/23'
    '13.107.236.0/22'
    '13.107.240.0/20'
    '13.108.0.0/14'
    '13.112.0.0/12'
    '13.128.0.0/9'
    '14.0.0.0/7'
    '16.0.0.0/4'
    '32.0.0.0/3'
    '64.0.0.0/3'
    '96.0.0.0/6'
    '100.0.0.0/10'
    '100.128.0.0/9'
    '101.0.0.0/8'
    '102.0.0.0/7'
    '104.0.0.0/5'
    '112.0.0.0/5'
    '120.0.0.0/6'
    '124.0.0.0/7'
    '126.0.0.0/8'
    '128.0.0.0/4'
    '144.0.0.0/6'
    '148.0.0.0/7'
    '150.0.0.0/9'
    '150.128.0.0/11'
    '150.160.0.0/13'
    '150.168.0.0/15'
    '150.170.0.0/16'
    '150.171.0.0/21'
    '150.171.8.0/22'
    '150.171.12.0/23'
    '150.171.14.0/24'
    '150.171.16.0/23'
    '150.171.21.0/24'
    '150.171.22.0/23'
    '150.171.24.0/21'
    '150.171.32.0/19'
    '150.171.64.0/18'
    '150.171.128.0/17'
    '150.172.0.0/14'
    '150.176.0.0/12'
    '150.192.0.0/10'
    '151.0.0.0/9'
    '151.128.0.0/10'
    '151.192.0.0/13'
    '151.200.0.0/14'
    '151.204.0.0/15'
    '151.207.0.0/16'
    '151.208.0.0/12'
    '151.224.0.0/11'
    '152.0.0.0/5'
    '160.0.0.0/5'
    '168.0.0.0/8'
    '169.0.0.0/9'
    '169.128.0.0/10'
    '169.192.0.0/11'
    '169.224.0.0/12'
    '169.240.0.0/13'
    '169.248.0.0/14'
    '169.252.0.0/15'
    '169.255.0.0/16'
    '170.0.0.0/7'
    '172.0.0.0/12'
    '172.32.0.0/11'
    '172.64.0.0/10'
    '172.128.0.0/9'
    '173.0.0.0/8'
    '174.0.0.0/7'
    '176.0.0.0/4'
    '192.0.1.0/24'
    '192.0.3.0/24'
    '192.0.4.0/22'
    '192.0.8.0/21'
    '192.0.16.0/20'
    '192.0.32.0/19'
    '192.0.64.0/18'
    '192.0.128.0/17'
    '192.1.0.0/16'
    '192.2.0.0/15'
    '192.4.0.0/14'
    '192.8.0.0/13'
    '192.16.0.0/12'
    '192.32.0.0/11'
    '192.64.0.0/12'
    '192.80.0.0/13'
    '192.88.0.0/18'
    '192.88.64.0/19'
    '192.88.96.0/23'
    '192.88.98.0/24'
    '192.88.100.0/22'
    '192.88.104.0/21'
    '192.88.112.0/20'
    '192.88.128.0/17'
    '192.89.0.0/16'
    '192.90.0.0/15'
    '192.92.0.0/14'
    '192.96.0.0/11'
    '192.128.0.0/11'
    '192.160.0.0/13'
    '192.169.0.0/16'
    '192.170.0.0/15'
    '192.172.0.0/14'
    '192.176.0.0/12'
    '192.192.0.0/10'
    '193.0.0.0/8'
    '194.0.0.0/7'
    '196.0.0.0/7'
    '198.0.0.0/12'
    '198.16.0.0/15'
    '198.20.0.0/14'
    '198.24.0.0/13'
    '198.32.0.0/12'
    '198.48.0.0/15'
    '198.50.0.0/16'
    '198.51.0.0/18'
    '198.51.64.0/19'
    '198.51.96.0/22'
    '198.51.101.0/24'
    '198.51.102.0/23'
    '198.51.104.0/21'
    '198.51.112.0/20'
    '198.51.128.0/17'
    '198.52.0.0/14'
    '198.56.0.0/13'
    '198.64.0.0/10'
    '198.128.0.0/9'
    '199.0.0.0/8'
    '200.0.0.0/7'
    '202.0.0.0/8'
    '203.0.0.0/18'
    '203.0.64.0/19'
    '203.0.96.0/20'
    '203.0.112.0/24'
    '203.0.114.0/23'
    '203.0.116.0/22'
    '203.0.120.0/21'
    '203.0.128.0/17'
    '203.1.0.0/16'
    '203.2.0.0/15'
    '203.4.0.0/14'
    '203.8.0.0/13'
    '203.16.0.0/12'
    '203.32.0.0/11'
    '203.64.0.0/10'
    '203.128.0.0/9'
    '204.0.0.0/6'
    '208.0.0.0/4'
```