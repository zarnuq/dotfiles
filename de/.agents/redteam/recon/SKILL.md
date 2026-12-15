---
name: redteam-recon
description: Category router for Recon, scanning, exposed services, frameworks. Read it, then open the one playbook the current step needs.
---

# Recon, scanning, exposed services, frameworks

Open a playbook by reading `<name>/SKILL.md` in this directory, then follow its links.

- [`recon-and-methodology`](recon-and-methodology/SKILL.md): Reconnaissance and methodology playbook. Use when mapping assets, discovering endpoints, fingerprinting technology, and building a structured testing plan for a new target.
- [`attack-surface-mapping`](attack-surface-mapping/SKILL.md): Draw a testable attack surface from one authorized target URL or one application. Use when the user says 攻击面, 供给面, 画攻击面, map the surface, application recon, find the business host, JS inventory, or when the only visible page is login. Derive hosts, APIs, keys, and the object graph from what the app already exposes. Do not open with directory brute or payload spray. Use when the user runs /attack-surface-mapping.
- [`scanning-tools`](scanning-tools/SKILL.md): This skill should be used when the user asks to "perform vulnerability scanning", "scan networks for open ports", "assess web application security", "scan wireless networks", "detect malware", "check cloud security", or "evaluate system compliance". It provides comprehensive guidance on security scanning tools and methodologies.
- [`shodan-reconnaissance`](shodan-reconnaissance/SKILL.md): This skill should be used when the user asks to "search for exposed devices on the internet," "perform Shodan reconnaissance," "find vulnerable services using Shodan," "scan IP ranges with Shodan," or "discover IoT devices and open ports." It provides comprehensive guidance for using Shodan's search engine, CLI, and API for penetration testing reconnaissance.
- [`unauthorized-access-common-services`](unauthorized-access-common-services/SKILL.md): Unauthorized access playbook for common exposed services. Use when Redis, Rsync, PHP-FPM, AJP/Ghostcat, Hadoop YARN, H2 Console, or similar management interfaces are exposed without authentication.
- [`network-protocol-attacks`](network-protocol-attacks/SKILL.md): Network protocol attack playbook. Use when exploiting layer 2/3 protocols including ARP spoofing, LLMNR/NBT-NS/mDNS poisoning, WPAD abuse, DHCPv6 attacks, VLAN hopping, STP manipulation, DNS spoofing, IPv6 attacks, and IDS/IPS evasion.
- [`metasploit-framework`](metasploit-framework/SKILL.md): This skill should be used when the user asks to "use Metasploit for penetration testing", "exploit vulnerabilities with msfconsole", "create payloads with msfvenom", "perform post-exploitation", "use auxiliary modules for scanning", or "develop custom exploits". It provides comprehensive guidance for leveraging the Metasploit Framework in security assessments.

## Routing notes (was `recon-for-sec`)

## Recon and Methodology Router

This is the starting router for new targets and unknown attack surfaces.

### When to Use

- You just received a new target and do not yet know what to test first
- You need to begin by drawing the surface from the application, then asset discovery, fingerprinting, and test-route planning
- You want to build follow-up testing on structured methodology instead of random payload enumeration

### Skill Map

- [Attack Surface Mapping](attack-surface-mapping/SKILL.md) — from one URL / one app, draw hosts, APIs, keys, and the object graph
- [Recon and Methodology](recon-and-methodology/SKILL.md)
- [Insecure Source Code Management](../web-client/insecure-source-code-management/SKILL.md) — .git/.svn/.hg exposure detection
- [Dependency Confusion](../web-client/dependency-confusion/SKILL.md) — Supply chain reconnaissance for internal package names

### Recommended Flow

1. Confirm in-scope assets and target type
2. Draw the surface from the application: [attack-surface-mapping](attack-surface-mapping/SKILL.md)
3. Route the inventory to [web-auth router](../web-auth/SKILL.md), [web-auth router](../web-auth/SKILL.md), [web-injection router](../web-injection/SKILL.md), or [web-auth router](../web-auth/SKILL.md)
