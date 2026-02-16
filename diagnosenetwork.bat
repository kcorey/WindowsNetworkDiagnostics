@echo off
REM *************************************************************************
REM Network Diagnostic Script
REM Tests DNS, IPv4/IPv6, interfaces, routes, ping/traceroute to your domains
REM Saves detailed log file to directory where .BAT is located, fallback to
REM Desktop, then fallback to TEMP.
REM Shows full log path at end.
REM *************************************************************************

REM --- Variables ---
setlocal enabledelayedexpansion
set domain1=stepup2bat.com
set domain2=www.stepup2bat.com
set domain3=green.stepup2bat.com
set domain4=blue.stepup2bat.com

REM --- Spinner (ANSI escape for line-overwrite on Win10+) ---
for /f %%a in ('powershell -NoProfile -Command "[char]27"') do set "ESC=%%a"
set "spinChars=-\|/"
set "spinIdx=0"

REM --- Determine Log Directory with Fallbacks ---
set "logDir=%~dp0Logs"
if not exist "%logDir%" (
    mkdir "%logDir%" >nul 2>&1
)
if exist "%logDir%" (
    goto logpathset
)

REM Fallback 1: Desktop
set "logDir=%USERPROFILE%\Desktop\NetworkDiagnosticsLogs"
mkdir "%logDir%" >nul 2>&1
if exist "%logDir%" (
    goto logpathset
)

REM Fallback 2: TEMP
set "logDir=%TEMP%\NetworkDiagnosticsLogs"
mkdir "%logDir%" >nul 2>&1

:logpathset
REM Use WMIC for locale-independent date/time (YYYYMMDD_HHMMSS)
for /f "skip=1" %%A in ('wmic os get localdatetime') do if not defined dt set "dt=%%A"
set "datestamp=%dt:~0,8%"
set "timestamp=%dt:~8,6%"
set "logFile=%logDir%\NetDiag_%COMPUTERNAME%_%datestamp%_%timestamp%.log"

echo === Logging to: %logFile% ===
echo === Directory: %logDir% ===

REM --- Start Logging ---
echo =============================== >> "%logFile%"
echo Network Diagnostic Log >> "%logFile%"
echo Date: %DATE% Time: %TIME% >> "%logFile%"
echo Computer: %COMPUTERNAME% >> "%logFile%"
echo User: %USERNAME% >> "%logFile%"
echo =============================== >> "%logFile%"

REM --- System & Adapter Info ---
echo. >> "%logFile%"
echo --- System Information --- >> "%logFile%"
call :spin "Gathering system info"
systeminfo >> "%logFile%" 2>&1

echo. >> "%logFile%"
echo --- IP Configuration --- >> "%logFile%"
call :spin "Reading IP config"
ipconfig /all >> "%logFile%" 2>&1

echo. >> "%logFile%"
echo --- ARP Cache --- >> "%logFile%"
call :spin "Reading ARP cache"
arp -a >> "%logFile%" 2>&1

echo. >> "%logFile%"
echo --- Routing Table --- >> "%logFile%"
call :spin "Reading route table"
route print >> "%logFile%" 2>&1

echo. >> "%logFile%"
echo --- Proxy ^& WinHTTP Settings --- >> "%logFile%"
call :spin "Checking proxy settings"
netsh winhttp show proxy >> "%logFile%" 2>&1

REM --- DNS Resolution ---
echo. >> "%logFile%"
echo --- DNS Lookup ^& Resolution --- >> "%logFile%"
for %%H in ("%domain1%" "%domain2%" "%domain3%" "%domain4%") do (
    set "host=%%~H"
    call :spin "DNS lookup: !host!"
    echo DNS records for !host! >> "%logFile%"
    nslookup !host! >> "%logFile%" 2>&1
    echo. >> "%logFile%"
)

REM --- Connectivity & Traceroute ---
echo. >> "%logFile%"
echo --- Ping ^& Tracert Tests --- >> "%logFile%"

REM Domains
for %%H in ("%domain1%" "%domain2%" "%domain3%" "%domain4%") do (
    set "host=%%~H"
    call :spin "Ping IPv4: !host!"
    echo Pinging !host! ^(IPv4^) >> "%logFile%"
    ping -4 !host! -n 4 >> "%logFile%" 2>&1
    call :spin "Tracert IPv4: !host!"
    echo Tracert IPv4 to !host! >> "%logFile%"
    tracert -d -4 !host! >> "%logFile%" 2>&1

    call :spin "Ping IPv6: !host!"
    echo Pinging !host! ^(IPv6^) >> "%logFile%"
    ping -6 !host! -n 4 >> "%logFile%" 2>&1
    call :spin "Tracert IPv6: !host!"
    echo Tracert IPv6 to !host! >> "%logFile%"
    tracert -d -6 !host! >> "%logFile%" 2>&1
    echo. >> "%logFile%"
)

REM --- Public Connectivity Tests ---
echo. >> "%logFile%"
echo --- Public Connectivity Tests --- >> "%logFile%"

call :spin "Ping Google DNS"
echo Pinging Google DNS (8.8.8.8) >> "%logFile%"
ping 8.8.8.8 -n 4 >> "%logFile%" 2>&1

call :spin "Tracert Google DNS"
echo Tracert to Google DNS >> "%logFile%"
tracert -d 8.8.8.8 >> "%logFile%" 2>&1

call :spin "Ping google.com"
echo Pinging google.com >> "%logFile%"
ping google.com -n 4 >> "%logFile%" 2>&1

call :spin "Tracert google.com"
echo Tracert to google.com >> "%logFile%"
tracert -d google.com >> "%logFile%" 2>&1

REM --- Show Result ---
echo. >> "%logFile%"
echo --- Finish --- >> "%logFile%"
<nul set /p "=!ESC![2K!ESC![1G"
echo Done!
echo Log saved to: %logFile%
echo Directory: %logDir%
echo Press any key to close...

pause >nul
exit /b

:spin
if "!spinIdx!"=="0" set "sc=-"
if "!spinIdx!"=="1" set "sc=\"
if "!spinIdx!"=="2" set "sc=|"
if "!spinIdx!"=="3" set "sc=/"
set /a "spinIdx=spinIdx + 1"
if !spinIdx! geq 4 set "spinIdx=0"
<nul set /p "=!ESC![2K!ESC![1G!sc! %~1"
goto :eof