---
name: redteam-web-injection
description: Category router for Web: injection, file and parser bugs, SSRF, WAF bypass. Read it, then open the one playbook the current step needs.
---

# Web: injection, file and parser bugs, SSRF, WAF bypass

Open a playbook by reading `<name>/SKILL.md` in this directory, then follow its links.

- [`sqli-sql-injection`](sqli-sql-injection/SKILL.md): SQL injection playbook. Use when input reaches SQL queries, authentication logic, sorting, filtering, reporting, or DB-specific blind and out-of-band execution paths.
- [`sqlmap-database-pentesting`](sqlmap-database-pentesting/SKILL.md): This skill should be used when the user asks to "automate SQL injection testing," "enumerate database structure," "extract database credentials using sqlmap," "dump tables and columns from a vulnerable database," or "perform automated database penetration testing." It provides comprehensive guidance for using SQLMap to detect and exploit SQL injection vulnerabilities.
- [`nosql-injection`](nosql-injection/SKILL.md): NoSQL injection playbook. Use when MongoDB-style operators, JSON query objects, flexible search filters, or backend query DSLs may allow data or logic abuse.
- [`cmdi-command-injection`](cmdi-command-injection/SKILL.md): Command injection playbook. Use when user input may reach shell commands, process execution, converters, import pipelines, or blind out-of-band command sinks.
- [`ssti-server-side-template-injection`](ssti-server-side-template-injection/SKILL.md): SSTI playbook. Use when template expressions, server-side rendering, preview features, or templating engines may evaluate attacker-controlled content.
- [`expression-language-injection`](expression-language-injection/SKILL.md): Expression Language injection playbook. Use when Java EL, SpEL, OGNL, or MVEL expressions may evaluate attacker-controlled input in Spring, Struts2, Confluence, or similar frameworks.
- [`jndi-injection`](jndi-injection/SKILL.md): JNDI injection playbook. Use when Java applications perform JNDI lookups with attacker-controlled names, especially via Log4j2, Spring, or any code path reaching InitialContext.lookup().
- [`deserialization-insecure`](deserialization-insecure/SKILL.md): Insecure deserialization playbook. Use when Java, PHP, or Python applications deserialize untrusted data via ObjectInputStream, unserialize, pickle, or similar mechanisms that may lead to RCE, file access, or privilege escalation.
- [`xxe-xml-external-entity`](xxe-xml-external-entity/SKILL.md): XXE playbook. Use when XML, SVG, OOXML, SOAP, or parser-driven imports may resolve external entities, files, or internal network resources.
- [`xslt-injection`](xslt-injection/SKILL.md): XSLT injection testing: processor fingerprinting, XXE and document() SSRF, EXSLT write primitives, PHP/Java/.NET extension RCE surfaces. Use when user-controlled XSLT/stylesheet input or transform endpoints are in scope.
- [`crlf-injection`](crlf-injection/SKILL.md): CRLF injection playbook. Use when user input reaches HTTP response headers, Location redirects, Set-Cookie values, or log files where carriage-return/line-feed characters can split or inject content.
- [`email-header-injection`](email-header-injection/SKILL.md): Email header injection and spoofing playbook. Use when testing contact forms, email APIs, password reset flows, or any feature that constructs SMTP messages with user-controlled fields. Covers CRLF injection in headers, SPF/DKIM/DMARC bypass, and phishing amplification.
- [`csv-formula-injection`](csv-formula-injection/SKILL.md): CSV/spreadsheet formula injection (DDE, Excel/LibreOffice, Google Sheets IMPORT*). Use when exports, imports, or user fields feed spreadsheets or reporting tools.
- [`prototype-pollution`](prototype-pollution/SKILL.md): Prototype pollution testing for JavaScript stacks. Use when user input is merged into objects (query parsers, JSON bodies, deep assign), when configuring libraries via untrusted keys, or when hunting RCE gadgets via polluted Object.prototype in Node or the browser.
- [`prototype-pollution/advanced.md`](prototype-pollution/advanced.md): Advanced prototype pollution playbook — server-side RCE, client-side gadgets, filter bypasses, and detection techniques. Companion to ../prototype-pollution/ for basics. Use when you've confirmed pollution and need to escalate to code execution or find framework-specific gadgets.
- [`type-juggling`](type-juggling/SKILL.md): PHP type juggling and weak comparison (`==`) bypass. Use when authentication, HMAC/signature checks, or token validation uses loose equality, numeric coercion, or hash comparisons without strict types — common in legacy PHP and CTF-style code paths.
- [`path-traversal-lfi`](path-traversal-lfi/SKILL.md): Path traversal and LFI playbook. Use when file paths, download endpoints, include operations, archive extraction, or wrapper behavior may expose filesystem control.
- [`upload-insecure-files`](upload-insecure-files/SKILL.md): Insecure file upload playbook. Use when testing upload validation, storage paths, processing pipelines, preview behavior, overwrite risks, and upload-to-RCE chains.
- [`ssrf-server-side-request-forgery`](ssrf-server-side-request-forgery/SKILL.md): SSRF playbook. Use when the server fetches URLs, resolves hostnames, imports remote content, or can be driven toward internal networks, cloud metadata, or secondary protocols.
- [`waf-bypass-techniques`](waf-bypass-techniques/SKILL.md): WAF bypass methodology and generic evasion techniques. Use when a web application firewall blocks injection payloads (SQLi, XSS, RCE) and you need to craft bypasses using encoding, protocol-level tricks, or WAF-specific weaknesses.
- [`ghost-bits-cast-attack`](ghost-bits-cast-attack/SKILL.md): Java "Ghost Bits" / Cast Attack playbook (Black Hat Asia 2026). Use when attacking Java services where 16-bit char is silently narrowed to 8-bit byte to bypass WAF/IDS for SQL injection, deserialization RCE, file upload (Webshell), path traversal, CRLF injection, request smuggling, and SMTP injection. Affects Tomcat, Spring, Jetty, Undertow, Vert.x, Jackson, Fastjson, Apache Commons BCEL, Apache HttpClient, Angus Mail, JDK HttpServer, Lettuce, Jodd, XMLWriter and re-enables many "patched" CVEs through WAF bypass.

## Routing notes (was `injection-checking`)

## Injection Testing Router

This is the routing entry point when input reaches a dangerous interpreter or execution environment.

After confirming this is an injection-class issue, use it to decide whether it is mainly browser context, database, template engine, server-side requests, XML parsing, or system commands.

### When to Use

- Input reaches HTML, JS, SQL, templates, URL fetchers, XML parsers, or shell
- You have not yet decided whether to start with XSS, SQLi, SSRF, XXE, SSTI, CMDi, or NoSQL
- You need to choose the correct deep-topic skill based on input flow

### Skill Map

- [XSS Cross Site Scripting](../web-client/xss-cross-site-scripting/SKILL.md)
- [SQLi SQL Injection](sqli-sql-injection/SKILL.md)
- [SSRF Server Side Request Forgery](ssrf-server-side-request-forgery/SKILL.md)
- [XXE XML External Entity](xxe-xml-external-entity/SKILL.md)
- [SSTI Server Side Template Injection](ssti-server-side-template-injection/SKILL.md)
- [CMDi Command Injection](cmdi-command-injection/SKILL.md)
- [NoSQL Injection](nosql-injection/SKILL.md)
- [Deserialization Insecure](deserialization-insecure/SKILL.md)
- [JNDI Injection](jndi-injection/SKILL.md)
- [Expression Language Injection](expression-language-injection/SKILL.md)
- [CRLF Injection](crlf-injection/SKILL.md)
- [Extra Injection Types (SSI, LDAP, XPath)](./EXTRA_INJECTION_TYPES.md)
- [Request Smuggling](../web-client/request-smuggling/SKILL.md)
- [Prototype Pollution](prototype-pollution/SKILL.md)
- [Type Juggling](type-juggling/SKILL.md)
- [HTTP Parameter Pollution](../web-auth/http-parameter-pollution/SKILL.md)
- [XSLT Injection](xslt-injection/SKILL.md)
- [CSV Formula Injection](csv-formula-injection/SKILL.md)

### Recommended Flow

1. First identify the final sink of the input
2. Then choose the topic skill that best matches that interpreter
3. Small payload samples and quick triage are merged into each main skill; no extra payload router is needed

### Related Categories

- [web-injection router](SKILL.md)

## Routing notes (was `file-access-vuln`)

## File Access Router

This is the routing entry point for filesystem paths, download endpoints, upload pipelines, and file preview handling.

### When to Use

- Parameters, filenames, download endpoints, or import flows influence file paths
- The target supports upload, preview, transcoding, extraction, sharing, download, or proxied file access
- You need to decide whether this is path traversal/LFI or an upload-validation/processing-chain issue

### Skill Map

- [Path Traversal LFI](path-traversal-lfi/SKILL.md): path traversal, file read, wrapper abuse, include chains
- [Upload Insecure Files](upload-insecure-files/SKILL.md): upload validation, storage paths, processing chains, overwrite risk, preview/share boundaries

### Recommended Flow

1. First identify whether the entry point is a path parameter, download endpoint, or upload workflow
2. Then locate whether the issue appears in accept, store, process, or serve stages
3. Small path-chain and upload-bypass samples are merged into the main topic skills; no separate payload entry is needed

### Related Categories

- [web-injection router](SKILL.md)
- [web-auth router](../web-auth/SKILL.md)
