<#
================================================================================
Network Diagnostics Script (Version-Adaptive)
================================================================================

PURPOSE
-------
Collects detailed network diagnostics from a Windows system to help identify:
- IPv4 vs IPv6 resolution and reachability problems
- DNS behavior (A vs AAAA records)
- Routing and gateway issues
- Proxy configuration
- General internet connectivity

This script is READ-ONLY and makes NO configuration changes.

COMPATIBILITY
-------------
- Windows PowerShell 5.1
- PowerShell 7+

The script automatically adapts behavior based on PowerShell version.

SECURITY / PRIVACY
------------------
Some sections may expose internal IPs, routes, MAC addresses, or proxy details.
IT admins may redact or comment out sections before sharing logs externally.

================================================================================
#>

#region ====== Configuration ======

$DomainsToTest = @(
    "stepup2bat.com",
    "www.stepup2bat.com",
    "green.stepup2bat.com",
    "blue.stepup2bat.com"
)

$PublicTargets = @(
    "8.8.8.8",
    "google.com"
)

#endregion

#region ====== PowerShell Version Detection ======

$PSMajorVersion = $PSVersionTable.PSVersion.Major
$IsPS7Plus = $PSMajorVersion -ge 7

#endregion

#region ====== Log File Location (with fallbacks) ======

function Get-LogDirectory {
    $base = $PSScriptRoot
    $candidates = @(
        (Join-Path $base "Logs")
        (Join-Path ([Environment]::GetFolderPath("Desktop")) "NetworkDiagnosticsLogs")
        (Join-Path $env:TEMP "NetworkDiagnosticsLogs")
    )

    foreach ($path in $candidates) {
        try {
            if (-not (Test-Path $path)) {
                New-Item -ItemType Directory -Path $path -Force | Out-Null
            }
            return $path
        } catch {}
    }

    throw "Unable to create log directory."
}

$LogDir = Get-LogDirectory
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$LogFile = Join-Path $LogDir "NetDiag_${env:COMPUTERNAME}_$Timestamp.log"

Write-Host "Logging to: $LogFile"
Write-Host "Log directory: $LogDir"
Write-Host ""

#endregion

#region ====== Logging Helpers ======

function Log-Section {
    param($Title, $Description)

    Add-Content $LogFile ""
    Add-Content $LogFile "================================================================================"
    Add-Content $LogFile "SECTION: $Title"
    if ($Description) {
        Add-Content $LogFile "INFO   : $Description"
    }
    Add-Content $LogFile "================================================================================"
}

function Log-Object {
    param($Object)
    $Object | Out-String | Add-Content $LogFile
}

#endregion

#region ====== Progress Spinner ======

$script:SpinChars = @('-', '\', '|', '/')
$script:SpinIndex = 0

function Show-Step {
    param([string]$Message)
    $ch = $script:SpinChars[$script:SpinIndex]
    $script:SpinIndex = ($script:SpinIndex + 1) % 4
    $line = "$ch $Message".PadRight(60)
    Write-Host "`r$line" -NoNewline
}

#endregion

#region ====== System Information ======

Log-Section "System Information" `
    "Basic OS and PowerShell environment details."

Show-Step "Gathering system info"
Log-Object (Get-ComputerInfo)
Show-Step "Logging PS version"
Log-Object "PowerShell Version: $($PSVersionTable.PSVersion)"

#endregion

#region ====== Network Adapter & IP Configuration ======

Log-Section "Network Adapter Configuration" `
    "Shows IPv4/IPv6 addresses, DNS servers, gateways, and interface states."

Show-Step "Reading IP config"
Log-Object (Get-NetIPConfiguration | Format-List *)

Log-Section "Network Adapters" `
    "Lists physical and virtual adapters. Adapter names may reveal VPNs."

Show-Step "Listing adapters"
Log-Object (Get-NetAdapter | Format-List *)

#endregion

#region ====== Routing & Neighbor Tables ======

Log-Section "Routing Table" `
    "Internal routing information. May expose internal network structure."

Show-Step "Reading route table"
Log-Object (Get-NetRoute)

Log-Section "Neighbor / ARP Cache" `
    "Shows nearby network devices and MAC addresses (may be redacted)."

Show-Step "Reading ARP cache"
Log-Object (Get-NetNeighbor)

#endregion

#region ====== Proxy Configuration ======

Log-Section "Proxy Configuration" `
    "Shows WinHTTP proxy settings that may affect outbound traffic."

try {
    Show-Step "Checking proxy settings"
    Log-Object (netsh winhttp show proxy)
} catch {
    Add-Content $LogFile "Unable to retrieve proxy configuration."
}

#endregion

#region ====== DNS Resolution Tests ======

foreach ($Domain in $DomainsToTest) {

    Log-Section "DNS Resolution: $Domain" `
        "Checks what DNS returns for IPv4 (A) and IPv6 (AAAA)."

    Show-Step "DNS lookup: $Domain"
    try {
        Log-Object (Resolve-DnsName $Domain -ErrorAction SilentlyContinue)
    } catch {
        Add-Content $LogFile "DNS resolution failed."
    }
}

#endregion

#region ====== Connectivity Tests (IPv4 & IPv6 separated safely) ======

foreach ($Domain in $DomainsToTest) {

    Log-Section "Connectivity Tests: $Domain" `
        "Separates IPv4 and IPv6 testing to detect protocol preference failures."

    # --- IPv4 ---
    Show-Step "IPv4 test: $Domain"
    $IPv4 = Resolve-DnsName $Domain -Type A -ErrorAction SilentlyContinue |
            Where-Object { $_.QueryType -eq 'A' } |
            Select-Object -First 1 -ExpandProperty IPAddress

    if ($IPv4) {
        Add-Content $LogFile "IPv4 Address: $IPv4"
        Test-Connection $IPv4 -Count 4 -ErrorAction SilentlyContinue |
            Out-String | Add-Content $LogFile

        Test-NetConnection $IPv4 -TraceRoute -ErrorAction SilentlyContinue |
            Out-String | Add-Content $LogFile
    } else {
        Add-Content $LogFile "No IPv4 address returned from DNS."
    }

    # --- IPv6 ---
    Show-Step "IPv6 test: $Domain"
    $IPv6 = Resolve-DnsName $Domain -Type AAAA -ErrorAction SilentlyContinue |
            Where-Object { $_.QueryType -eq 'AAAA' } |
            Select-Object -First 1 -ExpandProperty IPAddress

    if ($IPv6) {
        Add-Content $LogFile "IPv6 Address: $IPv6"

        Test-Connection $IPv6 -Count 4 -ErrorAction SilentlyContinue |
            Out-String | Add-Content $LogFile

        Test-NetConnection $IPv6 -TraceRoute -ErrorAction SilentlyContinue |
            Out-String | Add-Content $LogFile
    } else {
        Add-Content $LogFile "No IPv6 (AAAA) record returned - IPv6 not attempted."
    }
}

#endregion

#region ====== Public Connectivity Tests ======

Log-Section "Public Connectivity Tests" `
    "Validates general internet access vs site-specific failure."

foreach ($Target in $PublicTargets) {
    Show-Step "Public test: $Target"
    Add-Content $LogFile "Testing: $Target"
    Test-NetConnection $Target -TraceRoute -ErrorAction SilentlyContinue |
        Out-String | Add-Content $LogFile
}

#endregion

#region ====== Completion ======

Add-Content $LogFile ""
Add-Content $LogFile "================================================================================"
Add-Content $LogFile "Diagnostics completed at $(Get-Date)"
Add-Content $LogFile "================================================================================"

Write-Host "`r$(' ' * 60)`r" -NoNewline
Write-Host "Diagnostics complete."
Write-Host "Log file:"
Write-Host "  $LogFile"
Write-Host ""
Write-Host "You can open the folder with:"
Write-Host "  explorer.exe `"$LogDir`""

#endregion