---
name: redteam-linux-post
description: Category router for Linux privesc, post-exploitation, containers, pivoting. Read it, then open the one playbook the current step needs.
---

# Linux privesc, post-exploitation, containers, pivoting

Open a playbook by reading `<name>/SKILL.md` in this directory, then follow its links.

- [`linux-privilege-escalation`](linux-privilege-escalation/SKILL.md): Linux privilege escalation playbook. Use when you have low-privilege shell access and need to escalate to root via SUID/SGID binaries, capabilities, cron abuse, kernel exploits, misconfigurations, or credential harvesting on Linux systems.
- [`linux-lateral-movement`](linux-lateral-movement/SKILL.md): Linux lateral movement playbook. Use after gaining initial access to pivot across Linux hosts via SSH hijacking, credential harvesting, internal pivoting, D-Bus exploitation, sudo token reuse, and shared filesystem abuse.
- [`linux-security-bypass`](linux-security-bypass/SKILL.md): Linux security mechanism bypass playbook. Use when facing restricted bash/rbash, read-only or noexec filesystems, AppArmor, SELinux, seccomp filters, or audit logging that must be evaded during post-exploitation.
- [`container-escape-techniques`](container-escape-techniques/SKILL.md): Container escape playbook. Use when operating inside a Docker container, LXC, or Kubernetes pod and need to escape to the host via privileged mode, capabilities, Docker socket, cgroup abuse, namespace tricks, or runtime vulnerabilities.
- [`kubernetes-pentesting`](kubernetes-pentesting/SKILL.md): Kubernetes penetration testing playbook. Use when targeting Kubernetes clusters via API server, RBAC enumeration, service account abuse, etcd access, Kubelet API, pod escape, cloud-specific metadata, admission webhook bypass, and registry secrets.
- [`sandbox-escape-techniques`](sandbox-escape-techniques/SKILL.md): Sandbox escape playbook. Use when breaking out of Python sandbox, Lua sandbox, seccomp filter, chroot jail, container/Docker, browser sandbox, or namespace isolation to achieve unrestricted code execution or file access.
- [`reverse-shell-techniques`](reverse-shell-techniques/SKILL.md): Reverse shell techniques playbook. Use when establishing remote shells including language one-liners, encrypted shells (OpenSSL/socat/ncat), web shells, PTY upgrades, file transfer methods, PowerShell shells, and Windows payload generation.
- [`tunneling-and-pivoting`](tunneling-and-pivoting/SKILL.md): Tunneling and pivoting playbook. Use when establishing network tunnels through compromised hosts including SSH tunneling, Chisel, Ligolo-ng, socat, DNS/ICMP/HTTP tunneling, ProxyChains, and multi-layer pivoting strategies.
