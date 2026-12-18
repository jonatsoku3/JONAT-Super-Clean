# ![JONAT Super Clean — Windows remote access review](docs/neon/cover.svg?v=cinema1)

A Windows Forms dashboard for reviewing remote access software on a Windows PC. It brings together name-based matching, desktop reports and Microsoft Defender scan controls.

[PowerShell source](JONAT-SUPER-CLEAN-GUI.ps1) · [คู่มือภาษาไทย (PDF)](คู่มือผู้ใช้.pdf) · [Portfolio](https://github.com/jonatsoku3)

> [!WARNING]
> Several buttons change Windows settings immediately. Use a disposable VM or an authorized test PC with local access and a verified backup. A match may be a legitimate support tool. Lockdown or cleanup can disconnect you and prevent remote reconnection.

## Start with the report

![Scan targets, review matches and decide whether any action is needed](docs/neon/flow.svg)

Keep the [launcher](RUN-JONAT-SUPER-CLEAN-GUI.bat) and script in the same folder. Review both before launching. The batch file requests administrator rights and starts Windows PowerShell with an execution policy bypass for that process.

Choose **Scan Targets** and review `JONAT-scan-results.txt` on the Desktop. Check the matched names and locations with the PC owner. If you only need an inventory, stop here. Keep the exported reports private because they can include machine-specific details.

## What each control changes

| Control | Effect |
| --- | --- |
| Scan Targets | Searches for matching remote access tools and writes a report. A name match alone cannot establish whether a program is malicious. |
| Safe Lockdown | Changes Windows remote access settings, disables matching services and changes accessibility shortcuts. |
| Clean All | Attempts a restore point, stops matching processes, changes startup entries and tasks, attempts uninstalls and moves matched portable files to `JONAT-Remote-Quarantine` on the Desktop. The restore point can fail. |
| Defender Quick Scan | Requests a quick scan through Microsoft Defender. |
| Defender Offline Scan | Can restart the PC. Save open files first. |

## Code tour

In the [GUI script](JONAT-SUPER-CLEAN-GUI.ps1), start with `MatchTarget` to see how names are selected. Follow `ScanTargets` to the report, then compare `SafeLockdown` and `CleanAll` before choosing either action.

<details>
<summary>ข้อควรระวังภาษาไทย</summary>

เริ่มจาก Scan Targets แล้วตรวจรายงานบนเดสก์ท็อป โปรแกรมที่พบอาจเป็นเครื่องมือที่ใช้งานอยู่จริง ควรทดลองในเครื่องเสมือนที่สำรองข้อมูลแล้วเท่านั้น หลีกเลี่ยงการใช้งานผ่านรีโมต เพราะ Safe Lockdown และ Clean All อาจตัดการเชื่อมต่อ ปิดบริการ หรือถอนโปรแกรมได้

</details>

[06 / 06](https://github.com/jonatsoku3) · [Back to JOJO DEV TV →](https://github.com/jonatsoku3/JOJODEV_TV)
