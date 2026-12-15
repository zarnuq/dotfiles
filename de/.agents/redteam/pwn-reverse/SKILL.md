---
name: redteam-pwn-reverse
description: Category router for Binary exploitation and reverse engineering. Read it, then open the one playbook the current step needs.
---

# Binary exploitation and reverse engineering

Open a playbook by reading `<name>/SKILL.md` in this directory, then follow its links.

- [`stack-overflow-and-rop`](stack-overflow-and-rop/SKILL.md): Stack overflow and ROP playbook. Use when exploiting buffer overflows to hijack control flow via return address overwrite, ROP chains, ret2libc, ret2csu, ret2dlresolve, or SROP on Linux userland binaries.
- [`heap-exploitation`](heap-exploitation/SKILL.md): Heap exploitation playbook. Use when targeting ptmalloc2/glibc heap vulnerabilities including UAF, double free, overflow, off-by-one/null, and leveraging tcache/fastbin/unsortedbin attacks for arbitrary write or code execution.
- [`format-string-exploitation`](format-string-exploitation/SKILL.md): Format string exploitation playbook. Use when printf-family functions receive user-controlled format strings, enabling arbitrary stack reads (%p/%s), arbitrary memory writes (%n/%hn/%hhn), GOT/hook overwrites, and canary/libc/PIE leaks.
- [`arbitrary-write-to-rce`](arbitrary-write-to-rce/SKILL.md): Arbitrary write to RCE playbook. Use when you have an arbitrary write primitive (from heap exploitation, format string, or OOB write) and need to convert it into code execution by targeting GOT, hooks, _IO_FILE vtable, exit_funcs, TLS_dtor_list, modprobe_path, .fini_array, or C++ vtables.
- [`binary-protection-bypass`](binary-protection-bypass/SKILL.md): Binary protection bypass playbook. Use when identifying and bypassing ASLR, PIE, NX/DEP, stack canary, RELRO, FORTIFY_SOURCE, CET, and MTE protections in ELF binaries to enable exploitation.
- [`kernel-exploitation`](kernel-exploitation/SKILL.md): Linux kernel exploitation playbook. Use when exploiting kernel vulnerabilities (UAF, OOB, race condition, type confusion) for privilege escalation via commit_creds, modprobe_path overwrite, or kernel ROP chains in CTF and real-world scenarios.
- [`browser-exploitation-v8`](browser-exploitation-v8/SKILL.md): Browser and V8 exploitation playbook. Use when exploiting JavaScript engine vulnerabilities including JIT type confusion, incorrect bounds elimination, and V8 sandbox bypass to achieve renderer RCE and sandbox escape in Chrome/Chromium.
- [`anti-debugging-techniques`](anti-debugging-techniques/SKILL.md): Anti-debugging detection and bypass playbook. Use when reversing protected binaries that detect debuggers via ptrace, PEB flags, timing checks, or signal/exception handlers on Linux and Windows.
- [`code-obfuscation-deobfuscation`](code-obfuscation-deobfuscation/SKILL.md): Code obfuscation analysis and deobfuscation playbook. Use when reversing binaries protected by junk code, opaque predicates, self-modifying code, control flow flattening, VM protection, or string encryption.
- [`vm-and-bytecode-reverse`](vm-and-bytecode-reverse/SKILL.md): Custom VM and bytecode reverse engineering playbook. Use when CTF challenges or protected software implement custom virtual machines with proprietary bytecode, dispatcher loops, or maze-style challenges.
- [`symbolic-execution-tools`](symbolic-execution-tools/SKILL.md): Symbolic execution and constraint solving playbook. Use when solving CTF reversing challenges, recovering keys, bypassing checks, or automating binary analysis with angr, Z3, or Unicorn Engine.
