🛠 Network Diagnostic Tools — README

📌 Overview

This repository contains two scripts designed to help diagnose network connectivity issues between a client workstation and specified network services (including your website).
These tools can be run on a Windows workstation and produce detailed logs that can be reviewed by your IT admin or sent back to a support team for remote diagnosis.

Scripts included:
	•	NetworkDiagnostics.bat — A self-contained batch script for legacy support and simple diagnostics.
	•	NetworkDiag_PS.ps1 — A more modern PowerShell script that produces richer output and uses advanced cmdlets where available.

⸻

🚀 How to Use

📍 For End Users / Clients
	1.	Save both files (.bat and .ps1) somewhere you can find them (e.g., your Desktop).
	2.	.BAT Script
	•	Double-click NetworkDiagnostics.bat.
	•	A console window will open and the diagnostic will run automatically.
	•	When finished, it will display where the log file was saved.
	3.	PowerShell Script
	•	Right-click NetworkDiag_PS.ps1 → Run with PowerShell.
	•	If this is blocked, your admin can run:

PowerShell -ExecutionPolicy Bypass -File .\NetworkDiag_PS.ps1


	•	The script will log detailed results and, at the end, display the path to the log file.

The scripts are read-only and diagnostic — they do not modify system settings.

⸻

📦 What You Get

Both diagnostics will collect:
	•	Network adapter configurations with IPv4 & IPv6 addresses
	•	DNS resolution results for your configured hostnames
	•	Ping and traceroute outputs (IPv4 and IPv6)
	•	Default gateway and local network neighbor info
	•	Public connectivity tests to known services
	•	Routing table and proxy settings

The PowerShell script goes further by using modern networking cmdlets (Test-NetConnection, Resolve-DnsName, Get-NetIPConfiguration, etc.) for deeper visibility. ￼

⸻

🧑‍💻 For IT Administrators

🧠 What’s Logged

Each section of output is clearly delimited and labeled. Examples include:
	•	DNS Resolution: Shows what DNS servers returned for each hostname.
	•	Connectivity Tests: Both pings and traceroutes show where packets succeed or fail.
	•	Routing & Adapter Info: Confirms local network setup and default gateways.
	•	Public Tests: Helps distinguish between site-specific issues vs general internet connectivity problems.

This structure helps you quickly isolate where an issue resides.

⸻

🔐 Areas IT May Not Want to Share

The logs capture quite a bit of information — so for privacy/security, you may wish to edit or remove before sharing externally:

Section	Potentially Sensitive	Suggestion
Routing table	Internal network layout	Remove routes pointing to internal addresses
ARP / Neighbor cache	MAC addresses	Truncate or omit MAC addresses
Proxy settings	Local proxy details	Remove proxy IPs if internal only
Adapter names	Device identifiers	Strip adapter names or GUIDs

Each log section is annotated so you can see why it was included and decide whether to leave it in or redact before sharing.

⸻

🧾 Log Interpretation Tips (Admin)
	•	Resolve-DnsName results: A missing AAAA record means the client isn’t seeing IPv6 — which can explain timeouts on systems that prefer IPv6.
	•	Test-NetConnection / traceroutes: Look for hops that suddenly stop responding — they often identify where traffic is blocked (ISP, firewall, VPN, etc.).
	•	Public targets: If reaching google.com or known public IPs fails, the issue is likely with the local network beyond your service.

PowerShell’s Test-NetConnection is especially useful because it returns structured connection test results that indicate both connectivity and routing path details. ￼
