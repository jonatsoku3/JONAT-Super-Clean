# JONAT SUPER CLEAN GUI STABLE
# Defensive cleanup GUI for remote-control tools.
# Targets:
# AnyDesk, TeamViewer, RustDesk, UltraViewer, Supremo,
# Chrome Remote Desktop, VNC, RemotePC.
#
# Personal files are not deleted.
# Portable remote EXE files are moved to:
# Desktop\JONAT-Remote-Quarantine
#
# Run with Administrator through RUN-JONAT-SUPER-CLEAN-GUI.bat

$ErrorActionPreference = "Continue"

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$Desktop = [Environment]::GetFolderPath("Desktop")
$LogFile = Join-Path $Desktop "JONAT-SUPER-CLEAN-GUI-log.txt"
$ReportFile = Join-Path $Desktop "JONAT-SUPER-CLEAN-GUI-report.txt"
$Quarantine = Join-Path $Desktop "JONAT-Remote-Quarantine"

New-Item -ItemType Directory -Path $Quarantine -Force | Out-Null
"JONAT SUPER CLEAN GUI started: $(Get-Date)" | Out-File $LogFile -Encoding UTF8

$Targets = @(
    "AnyDesk",
    "TeamViewer",
    "TeamViewerQS",
    "RustDesk",
    "UltraViewer",
    "Supremo",
    "Chrome Remote Desktop",
    "ChromeRemoteDesktop",
    "RemotePC",
    "VNC",
    "TightVNC",
    "RealVNC",
    "UltraVNC",
    "TigerVNC",
    "WinVNC",
    "tvnviewer",
    "tvnserver",
    "vncviewer",
    "vncserver",
    "winvnc",
    "remoting_host",
    "ChromeRemoteDesktopHost"
)

$ProcNames = @(
    "AnyDesk",
    "TeamViewer",
    "TeamViewerQS",
    "RustDesk",
    "UltraViewer",
    "Supremo",
    "RemotePC",
    "ChromeRemoteDesktopHost",
    "remoting_host",
    "winvnc",
    "vncviewer",
    "vncserver",
    "tvnviewer",
    "tvnserver"
)

$FilePatterns = @(
    "*AnyDesk*.exe",
    "*TeamViewer*.exe",
    "*TeamViewerQS*.exe",
    "*RustDesk*.exe",
    "*UltraViewer*.exe",
    "*Supremo*.exe",
    "*RemotePC*.exe",
    "*ChromeRemoteDesktop*.exe",
    "*Chrome*Remote*Desktop*.exe",
    "*remoting_host*.exe",
    "*VNC*.exe",
    "*vnc*.exe",
    "*TightVNC*.exe",
    "*RealVNC*.exe",
    "*UltraVNC*.exe",
    "*TigerVNC*.exe",
    "*WinVNC*.exe",
    "*winvnc*.exe",
    "*tvnviewer*.exe",
    "*tvnserver*.exe",
    "*vncviewer*.exe",
    "*vncserver*.exe"
)

function IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $p = New-Object Security.Principal.WindowsPrincipal($id)
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function MatchTarget {
    param([string]$Text)

    if (-not $Text) {
        return $false
    }

    foreach ($t in $Targets) {
        if ($Text -like "*$t*") {
            return $true
        }
    }

    return $false
}

function GetSearchDirs {
    $dirs = @(
        "$env:USERPROFILE\Desktop",
        "$env:USERPROFILE\Downloads",
        "$env:USERPROFILE\Documents",
        "$env:USERPROFILE\OneDrive\Desktop",
        "$env:USERPROFILE\OneDrive\Downloads",
        "$env:USERPROFILE\OneDrive\Documents",
        "$env:APPDATA",
        "$env:LOCALAPPDATA",
        "$env:TEMP",
        "C:\ProgramData",
        "C:\Program Files",
        "C:\Program Files (x86)",
        "C:\MAMP"
    )

    return $dirs | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique
}

function Log {
    param([string]$Message)

    $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $Message"
    $line | Out-File $LogFile -Append -Encoding UTF8

    if ($script:LogBox) {
        $script:LogBox.AppendText($line + [Environment]::NewLine)
        $script:LogBox.SelectionStart = $script:LogBox.Text.Length
        $script:LogBox.ScrollToCaret()
        [System.Windows.Forms.Application]::DoEvents()
    }
}

function Status {
    param([string]$Message)

    $script:StatusLabel.Text = $Message
    Log $Message
    [System.Windows.Forms.Application]::DoEvents()
}

function Buttons {
    param([bool]$Enabled)

    foreach ($b in $script:Buttons) {
        $b.Enabled = $Enabled
    }

    [System.Windows.Forms.Application]::DoEvents()
}

function StopRemoteProcesses {
    Status "Stopping remote processes..."

    foreach ($p in $ProcNames) {
        Get-Process -Name $p -ErrorAction SilentlyContinue | ForEach-Object {
            Log "Stop process: $($_.ProcessName) PID=$($_.Id)"
            Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
        }
    }

    Get-Process -ErrorAction SilentlyContinue | ForEach-Object {
        $path = $null

        try {
            $path = $_.Path
        } catch {}

        if ((MatchTarget $_.ProcessName) -or (MatchTarget $path)) {
            Log "Stop process by match: $($_.ProcessName) PID=$($_.Id) PATH=$path"
            Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
        }
    }
}

function LockWindowsRemoteAccess {
    Status "Locking Windows remote access..."

    try {
        Set-NetFirewallProfile -Profile Domain,Private,Public -Enabled True
        Log "Firewall enabled"
    } catch {
        Log "Firewall error: $($_.Exception.Message)"
    }

    try {
        Set-ItemProperty -Path "HKLM:\System\CurrentControlSet\Control\Terminal Server" -Name "fDenyTSConnections" -Value 1
        Disable-NetFirewallRule -DisplayGroup "Remote Desktop" -ErrorAction SilentlyContinue
        Log "Remote Desktop disabled"
    } catch {
        Log "Remote Desktop error: $($_.Exception.Message)"
    }

    try {
        New-Item -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance" -Force | Out-Null
        Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance" -Name "fAllowToGetHelp" -Value 0
        Log "Remote Assistance disabled"
    } catch {
        Log "Remote Assistance error: $($_.Exception.Message)"
    }

    try {
        Stop-Service RemoteRegistry -Force -ErrorAction SilentlyContinue
        Set-Service RemoteRegistry -StartupType Disabled -ErrorAction SilentlyContinue
        Log "Remote Registry disabled"
    } catch {
        Log "Remote Registry error: $($_.Exception.Message)"
    }
}

function DisableRemoteServices {
    Status "Disabling remote services..."

    Get-Service -ErrorAction SilentlyContinue | ForEach-Object {
        if ((MatchTarget $_.Name) -or (MatchTarget $_.DisplayName)) {
            Log "Disable service: $($_.Name) / $($_.DisplayName)"
            Stop-Service -Name $_.Name -Force -ErrorAction SilentlyContinue
            Set-Service -Name $_.Name -StartupType Disabled -ErrorAction SilentlyContinue
        }
    }
}

function RemoveStartupEntries {
    Status "Removing startup entries..."

    $paths = @(
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run",
        "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run",
        "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run"
    )

    foreach ($path in $paths) {
        if (Test-Path $path) {
            $props = Get-ItemProperty $path

            foreach ($prop in $props.PSObject.Properties) {
                if ($prop.Name -match "^PS") {
                    continue
                }

                $value = [string]$prop.Value

                if ((MatchTarget $prop.Name) -or (MatchTarget $value)) {
                    Log "Remove startup: $($prop.Name) = $value"
                    Remove-ItemProperty -Path $path -Name $prop.Name -ErrorAction SilentlyContinue
                }
            }
        }
    }

    $startupFolders = @(
        "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup",
        "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Startup"
    )

    foreach ($folder in $startupFolders) {
        if (Test-Path $folder) {
            Get-ChildItem -Path $folder -Force -ErrorAction SilentlyContinue | ForEach-Object {
                if (MatchTarget $_.Name) {
                    $dest = Join-Path $Quarantine ($_.Name + "." + [guid]::NewGuid().ToString() + ".quarantine")
                    Log "Quarantine startup file: $($_.FullName)"
                    Move-Item -LiteralPath $_.FullName -Destination $dest -Force -ErrorAction SilentlyContinue
                }
            }
        }
    }
}

function DisableScheduledTasks {
    Status "Disabling scheduled tasks..."

    try {
        Get-ScheduledTask | ForEach-Object {
            $task = $_
            $text = "$($task.TaskName) $($task.TaskPath) "

            try {
                foreach ($a in $task.Actions) {
                    $text += " $($a.Execute) $($a.Arguments)"
                }
            } catch {}

            if (MatchTarget $text) {
                Log "Disable task: $($task.TaskPath)$($task.TaskName)"
                Disable-ScheduledTask -TaskName $task.TaskName -TaskPath $task.TaskPath -ErrorAction SilentlyContinue | Out-Null
            }
        }
    } catch {
        Log "Task error: $($_.Exception.Message)"
    }
}

function UninstallInstalledApps {
    Status "Uninstalling installed remote apps..."

    $keys = @(
        "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )

    foreach ($key in $keys) {
        Get-ItemProperty $key -ErrorAction SilentlyContinue | ForEach-Object {
            if ($_.DisplayName -and (MatchTarget $_.DisplayName)) {
                $name = $_.DisplayName
                Log "Found installed app: $name"

                $cmd = $_.QuietUninstallString

                if (-not $cmd) {
                    $cmd = $_.UninstallString
                }

                if ($cmd) {
                    try {
                        if ($cmd -match "msiexec") {
                            $guid = [regex]::Match($cmd, '\{[A-Fa-f0-9\-]+\}').Value

                            if ($guid) {
                                Start-Process "msiexec.exe" -ArgumentList "/x $guid /qn /norestart" -Wait
                            }
                        } else {
                            Start-Process "cmd.exe" -ArgumentList "/c $cmd" -Wait
                        }

                        Log "Uninstall attempted: $name"
                    } catch {
                        Log "Uninstall failed: $name | $($_.Exception.Message)"
                    }
                } else {
                    Log "No uninstall command: $name"
                }
            }
        }
    }
}

function QuarantinePortableFiles {
    Status "Quarantining portable remote EXE files..."

    foreach ($dir in (GetSearchDirs)) {
        foreach ($pattern in $FilePatterns) {
            Get-ChildItem -Path $dir -Filter $pattern -Recurse -Force -File -ErrorAction SilentlyContinue | ForEach-Object {
                if ($_.FullName -like "$Quarantine*") {
                    return
                }

                $dest = Join-Path $Quarantine ($_.Name + "." + [guid]::NewGuid().ToString() + ".quarantine")
                Log "Quarantine file: $($_.FullName)"
                Move-Item -LiteralPath $_.FullName -Destination $dest -Force -ErrorAction SilentlyContinue
            }
        }
    }
}

function DisableAccessibilityHotkeys {
    Status "Disabling Narrator and Sticky Keys hotkeys..."

    try {
        New-Item -Path "HKCU:\Software\Microsoft\Narrator\NoRoam" -Force | Out-Null
        Set-ItemProperty -Path "HKCU:\Software\Microsoft\Narrator\NoRoam" -Name "WinEnterLaunchEnabled" -Type DWord -Value 0 -ErrorAction SilentlyContinue

        New-Item -Path "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Accessibility" -Force | Out-Null
        Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Accessibility" -Name "Configuration" -Value "" -ErrorAction SilentlyContinue

        New-Item -Path "HKCU:\Control Panel\Accessibility\StickyKeys" -Force | Out-Null
        New-Item -Path "HKCU:\Control Panel\Accessibility\Keyboard Response" -Force | Out-Null
        New-Item -Path "HKCU:\Control Panel\Accessibility\ToggleKeys" -Force | Out-Null

        Set-ItemProperty -Path "HKCU:\Control Panel\Accessibility\StickyKeys" -Name "Flags" -Value "506" -ErrorAction SilentlyContinue
        Set-ItemProperty -Path "HKCU:\Control Panel\Accessibility\Keyboard Response" -Name "Flags" -Value "122" -ErrorAction SilentlyContinue
        Set-ItemProperty -Path "HKCU:\Control Panel\Accessibility\ToggleKeys" -Name "Flags" -Value "58" -ErrorAction SilentlyContinue

        Log "Accessibility hotkeys disabled"
    } catch {
        Log "Accessibility error: $($_.Exception.Message)"
    }
}

function ExportReports {
    Status "Exporting reports..."

    try {
        Get-Process | Sort-Object ProcessName | Select-Object ProcessName,Id,Path |
            Format-Table -AutoSize |
            Out-File (Join-Path $Desktop "JONAT-processes.txt") -Encoding UTF8
    } catch {}

    try {
        Get-Service | Sort-Object Name | Select-Object Name,Status,StartType,DisplayName |
            Format-Table -AutoSize |
            Out-File (Join-Path $Desktop "JONAT-services.txt") -Encoding UTF8
    } catch {}

    try {
        Get-ScheduledTask | Select-Object TaskPath,TaskName,State |
            Sort-Object TaskPath,TaskName |
            Format-Table -AutoSize |
            Out-File (Join-Path $Desktop "JONAT-scheduled-tasks.txt") -Encoding UTF8
    } catch {}

    try {
        Get-ItemProperty "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
                         "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
                         "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*" -ErrorAction SilentlyContinue |
            Where-Object { $_.DisplayName } |
            Select-Object DisplayName,DisplayVersion,Publisher |
            Sort-Object DisplayName |
            Out-File (Join-Path $Desktop "JONAT-installed-programs.txt") -Encoding UTF8
    } catch {}

    @(
        "JONAT SUPER CLEAN GUI REPORT",
        "Generated: $(Get-Date)",
        "",
        "Targets:",
        "AnyDesk, TeamViewer, RustDesk, UltraViewer, Supremo, Chrome Remote Desktop, VNC, RemotePC",
        "",
        "Actions:",
        "- Stop remote processes",
        "- Disable remote services",
        "- Uninstall installed remote apps",
        "- Remove startup entries",
        "- Disable scheduled tasks",
        "- Quarantine portable EXE files including (1), (2), (3)",
        "- Disable Remote Desktop, Remote Assistance, Remote Registry",
        "- Enable Firewall",
        "- Disable Narrator and Sticky Keys hotkeys",
        "",
        "Quarantine:",
        $Quarantine,
        "",
        "Log:",
        $LogFile
    ) | Out-File $ReportFile -Encoding UTF8
}

function ScanTargets {
    Buttons $false

    try {
        Status "Scanning..."

        $found = New-Object System.Collections.Generic.List[string]

        Get-Process -ErrorAction SilentlyContinue | ForEach-Object {
            $path = $null

            try {
                $path = $_.Path
            } catch {}

            if ((MatchTarget $_.ProcessName) -or (MatchTarget $path)) {
                $found.Add("PROCESS: $($_.ProcessName) PID=$($_.Id) $path")
            }
        }

        Get-Service -ErrorAction SilentlyContinue | ForEach-Object {
            if ((MatchTarget $_.Name) -or (MatchTarget $_.DisplayName)) {
                $found.Add("SERVICE: $($_.Name) $($_.Status) $($_.DisplayName)")
            }
        }

        try {
            Get-ScheduledTask | ForEach-Object {
                $task = $_
                $text = "$($task.TaskName) $($task.TaskPath) "

                try {
                    foreach ($a in $task.Actions) {
                        $text += " $($a.Execute) $($a.Arguments)"
                    }
                } catch {}

                if (MatchTarget $text) {
                    $found.Add("TASK: $($task.TaskPath)$($task.TaskName)")
                }
            }
        } catch {}

        foreach ($dir in (GetSearchDirs)) {
            foreach ($pattern in $FilePatterns) {
                Get-ChildItem -Path $dir -Filter $pattern -Recurse -Force -File -ErrorAction SilentlyContinue | ForEach-Object {
                    if ($_.FullName -notlike "$Quarantine*") {
                        $found.Add("FILE: $($_.FullName)")
                    }
                }
            }
        }

        $scanFile = Join-Path $Desktop "JONAT-scan-results.txt"

        if ($found.Count -gt 0) {
            $found | Sort-Object -Unique | Out-File $scanFile -Encoding UTF8
            Log "Scan found $($found.Count) item(s). Results: $scanFile"
            [System.Windows.Forms.MessageBox]::Show("Scan found $($found.Count) item(s). Results saved on Desktop.", "Scan Complete", "OK", "Warning") | Out-Null
        } else {
            Log "Scan found no target items."
            [System.Windows.Forms.MessageBox]::Show("No target items found in scanned locations.", "Scan Complete", "OK", "Information") | Out-Null
        }

        Status "Scan complete"
    } finally {
        Buttons $true
    }
}

function SafeLockdown {
    Buttons $false

    try {
        LockWindowsRemoteAccess
        DisableRemoteServices
        DisableAccessibilityHotkeys
        ExportReports

        Status "Safe Lockdown complete"
        [System.Windows.Forms.MessageBox]::Show("Safe Lockdown complete. Restart is recommended.", "Done", "OK", "Information") | Out-Null
    } finally {
        Buttons $true
    }
}

function CleanAll {
    $answer = [System.Windows.Forms.MessageBox]::Show(
        "This will stop, uninstall, disable, and quarantine remote-control tools. Personal files will not be deleted. Continue?",
        "Confirm Clean All",
        "YesNo",
        "Warning"
    )

    if ($answer -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    Buttons $false

    try {
        try {
            Checkpoint-Computer -Description "Before JONAT SUPER CLEAN GUI" -RestorePointType "MODIFY_SETTINGS"
            Log "Restore point created"
        } catch {
            Log "Restore point skipped or failed: $($_.Exception.Message)"
        }

        StopRemoteProcesses
        DisableRemoteServices
        LockWindowsRemoteAccess
        RemoveStartupEntries
        DisableScheduledTasks
        UninstallInstalledApps
        StopRemoteProcesses
        QuarantinePortableFiles
        DisableAccessibilityHotkeys
        ExportReports

        Status "Clean All complete"
        [System.Windows.Forms.MessageBox]::Show("Clean All complete. Restart your computer now.", "Done", "OK", "Information") | Out-Null
    } finally {
        Buttons $true
    }
}

function QuickScan {
    Buttons $false

    try {
        Status "Starting Microsoft Defender Quick Scan..."

        try {
            Start-MpScan -ScanType QuickScan
            Log "Defender Quick Scan started"
        } catch {
            Log "Quick Scan error: $($_.Exception.Message)"
            [System.Windows.Forms.MessageBox]::Show("Could not start Quick Scan from script. Open Windows Security manually.", "Defender", "OK", "Warning") | Out-Null
        }

        try {
            Start-Process "windowsdefender:"
        } catch {}

        Status "Defender action complete"
    } finally {
        Buttons $true
    }
}

function OfflineScan {
    $answer = [System.Windows.Forms.MessageBox]::Show(
        "Microsoft Defender Offline Scan will restart the computer. Continue?",
        "Confirm Offline Scan",
        "YesNo",
        "Warning"
    )

    if ($answer -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    try {
        Log "Starting Defender Offline Scan"
        Start-MpWDOScan
    } catch {
        Log "Offline Scan error: $($_.Exception.Message)"
        [System.Windows.Forms.MessageBox]::Show("Could not start Offline Scan from script. Open Windows Security manually.", "Defender", "OK", "Warning") | Out-Null
    }
}

function OpenPath {
    param([string]$Path)

    if (Test-Path $Path) {
        Start-Process $Path
    } else {
        [System.Windows.Forms.MessageBox]::Show("Not found: $Path", "Open", "OK", "Information") | Out-Null
    }
}

if (-not (IsAdmin)) {
    [System.Windows.Forms.MessageBox]::Show("Please run as Administrator.", "Admin Required", "OK", "Error") | Out-Null
    exit
}

$form = New-Object System.Windows.Forms.Form
$form.Text = "JONAT SUPER CLEAN SYSTEM"
$form.Size = New-Object System.Drawing.Size(940,650)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedSingle"
$form.MaximizeBox = $false
$form.BackColor = [System.Drawing.Color]::FromArgb(17,24,39)

$title = New-Object System.Windows.Forms.Label
$title.Text = "JONAT SUPER CLEAN SYSTEM"
$title.Font = New-Object System.Drawing.Font("Segoe UI",22,[System.Drawing.FontStyle]::Bold)
$title.ForeColor = [System.Drawing.Color]::White
$title.AutoSize = $true
$title.Location = New-Object System.Drawing.Point(28,22)
$form.Controls.Add($title)

$sub = New-Object System.Windows.Forms.Label
$sub.Text = "Clean remote tools: AnyDesk, TeamViewer, RustDesk, UltraViewer, Supremo, Chrome Remote Desktop, VNC, RemotePC"
$sub.Font = New-Object System.Drawing.Font("Segoe UI",10)
$sub.ForeColor = [System.Drawing.Color]::FromArgb(203,213,225)
$sub.AutoSize = $true
$sub.Location = New-Object System.Drawing.Point(32,66)
$form.Controls.Add($sub)

$left = New-Object System.Windows.Forms.Panel
$left.BackColor = [System.Drawing.Color]::FromArgb(31,41,55)
$left.Location = New-Object System.Drawing.Point(30,100)
$left.Size = New-Object System.Drawing.Size(300,480)
$form.Controls.Add($left)

function NewButton {
    param(
        [string]$Text,
        [int]$Y,
        [int]$R,
        [int]$G,
        [int]$B
    )

    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = $Text
    $btn.Font = New-Object System.Drawing.Font("Segoe UI",11,[System.Drawing.FontStyle]::Bold)
    $btn.Size = New-Object System.Drawing.Size(250,42)
    $btn.Location = New-Object System.Drawing.Point(25,$Y)
    $btn.FlatStyle = "Flat"
    $btn.FlatAppearance.BorderSize = 0
    $btn.BackColor = [System.Drawing.Color]::FromArgb($R,$G,$B)
    $btn.ForeColor = [System.Drawing.Color]::White
    $left.Controls.Add($btn)

    return $btn
}

$btnScan = NewButton "Scan Targets" 25 37 99 235
$btnLock = NewButton "Safe Lockdown" 80 37 99 235
$btnClean = NewButton "Clean All" 135 220 38 38
$btnQuick = NewButton "Defender Quick Scan" 190 37 99 235
$btnOffline = NewButton "Defender Offline Scan" 245 234 88 12
$btnApps = NewButton "Open Installed Apps" 300 37 99 235
$btnReport = NewButton "Open Report" 355 22 163 74
$btnQ = NewButton "Open Quarantine" 410 22 163 74

$script:Buttons = @(
    $btnScan,
    $btnLock,
    $btnClean,
    $btnQuick,
    $btnOffline,
    $btnApps,
    $btnReport,
    $btnQ
)

$box = New-Object System.Windows.Forms.Panel
$box.BackColor = [System.Drawing.Color]::FromArgb(15,23,42)
$box.Location = New-Object System.Drawing.Point(355,100)
$box.Size = New-Object System.Drawing.Size(535,120)
$form.Controls.Add($box)

$st = New-Object System.Windows.Forms.Label
$st.Text = "Status"
$st.Font = New-Object System.Drawing.Font("Segoe UI",13,[System.Drawing.FontStyle]::Bold)
$st.ForeColor = [System.Drawing.Color]::White
$st.Location = New-Object System.Drawing.Point(18,15)
$st.Size = New-Object System.Drawing.Size(490,28)
$box.Controls.Add($st)

$script:StatusLabel = New-Object System.Windows.Forms.Label
$script:StatusLabel.Text = "Ready"
$script:StatusLabel.Font = New-Object System.Drawing.Font("Segoe UI",10)
$script:StatusLabel.ForeColor = [System.Drawing.Color]::FromArgb(203,213,225)
$script:StatusLabel.Location = New-Object System.Drawing.Point(20,52)
$script:StatusLabel.Size = New-Object System.Drawing.Size(490,55)
$box.Controls.Add($script:StatusLabel)

$script:LogBox = New-Object System.Windows.Forms.TextBox
$script:LogBox.Multiline = $true
$script:LogBox.ScrollBars = "Vertical"
$script:LogBox.ReadOnly = $true
$script:LogBox.BackColor = [System.Drawing.Color]::FromArgb(2,6,23)
$script:LogBox.ForeColor = [System.Drawing.Color]::FromArgb(226,232,240)
$script:LogBox.Font = New-Object System.Drawing.Font("Consolas",9)
$script:LogBox.Location = New-Object System.Drawing.Point(355,245)
$script:LogBox.Size = New-Object System.Drawing.Size(535,335)
$form.Controls.Add($script:LogBox)

$foot = New-Object System.Windows.Forms.Label
$foot.Text = "Reports are saved on Desktop. Restart after Clean All."
$foot.Font = New-Object System.Drawing.Font("Segoe UI",9)
$foot.ForeColor = [System.Drawing.Color]::FromArgb(148,163,184)
$foot.AutoSize = $true
$foot.Location = New-Object System.Drawing.Point(32,590)
$form.Controls.Add($foot)

$btnScan.Add_Click({ ScanTargets })
$btnLock.Add_Click({ SafeLockdown })
$btnClean.Add_Click({ CleanAll })
$btnQuick.Add_Click({ QuickScan })
$btnOffline.Add_Click({ OfflineScan })
$btnApps.Add_Click({ try { Start-Process "ms-settings:appsfeatures" } catch {} })
$btnReport.Add_Click({ OpenPath $ReportFile })
$btnQ.Add_Click({ OpenPath $Quarantine })

Log "GUI loaded"
[void]$form.ShowDialog()