---
name: redteam-windows-ad
description: Category router for Windows and Active Directory. Read it, then open the one playbook the current step needs.
---

# Windows and Active Directory

Open a playbook by reading `<name>/SKILL.md` in this directory, then follow its links.

- [`active-directory-attacks`](active-directory-attacks/SKILL.md): This skill should be used when the user asks to "attack Active Directory", "exploit AD", "Kerberoasting", "DCSync", "pass-the-hash", "BloodHound enumeration", "Golden Ticket", "Silver Ticket", "AS-REP roasting", "NTLM relay", or needs guidance on Windows domain penetration testing.
- [`active-directory-kerberos-attacks`](active-directory-kerberos-attacks/SKILL.md): Kerberos attack playbook for Active Directory. Use when targeting AD authentication via AS-REP roasting, Kerberoasting, golden/silver/diamond tickets, delegation abuse, or pass-the-ticket attacks.
- [`active-directory-acl-abuse`](active-directory-acl-abuse/SKILL.md): Active Directory ACL abuse playbook. Use when exploiting misconfigured AD permissions including GenericAll, WriteDACL, DCSync rights, shadow credentials, LAPS reading, GPO abuse, and BloodHound-guided attack paths.
- [`active-directory-certificate-services`](active-directory-certificate-services/SKILL.md): AD Certificate Services attack playbook. Use when targeting misconfigured AD CS for privilege escalation via ESC1-ESC13 template abuse, NTLM relay to enrollment, CA officer abuse, and certificate-based persistence.
- [`ntlm-relay-coercion`](ntlm-relay-coercion/SKILL.md): NTLM relay and authentication coercion playbook. Use when capturing and relaying NTLM authentication to escalate privileges via SMB, LDAP, HTTP, or MSSQL relay targets, combined with PetitPotam, PrinterBug, and other coercion methods.
- [`windows-privilege-escalation`](windows-privilege-escalation/SKILL.md): Windows local privilege escalation playbook. Use when you have low-privilege shell access on Windows and need to escalate via token abuse, Potato exploits, service misconfigurations, DLL hijacking, UAC bypass, or registry autoruns.
- [`windows-lateral-movement`](windows-lateral-movement/SKILL.md): Windows lateral movement playbook. Use when pivoting between Windows hosts via PsExec, WMI, WinRM, DCOM, RDP, pass-the-hash, overpass-the-hash, or pass-the-ticket techniques.
- [`windows-av-evasion`](windows-av-evasion/SKILL.md): AV/EDR evasion playbook for Windows. Use when bypassing AMSI, ETW, .NET assembly detection, shellcode execution, process injection, API hooking, and signature-based detection on Windows endpoints.
