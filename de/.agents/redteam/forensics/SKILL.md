---
name: redteam-forensics
description: Category router for Forensics, memory, traffic, stego. Read it, then open the one playbook the current step needs.
---

# Forensics, memory, traffic, stego

Open a playbook by reading `<name>/SKILL.md` in this directory, then follow its links.

- [`memory-forensics-volatility`](memory-forensics-volatility/SKILL.md): Memory forensics playbook using Volatility 2/3. Use when analyzing memory dumps for malware analysis, credential extraction, process investigation, code injection detection, and incident response timeline reconstruction.
- [`traffic-analysis-pcap`](traffic-analysis-pcap/SKILL.md): Traffic analysis and PCAP forensics playbook. Use when analyzing network captures including Wireshark filters, protocol analysis (HTTP/DNS/FTP/SMTP/USB/WiFi), data extraction, covert channel detection, PCAP repair, TLS decryption, and tshark command-line analysis.
- [`traffic-analysis-pcap/wireshark.md`](traffic-analysis-pcap/wireshark.md): This skill should be used when the user asks to "analyze network traffic with Wireshark", "capture packets for troubleshooting", "filter PCAP files", "follow TCP/UDP streams", "detect network anomalies", "investigate suspicious traffic", or "perform protocol analysis". It provides comprehensive techniques for network packet capture, filtering, and analysis using Wireshark.
- [`steganography-techniques`](steganography-techniques/SKILL.md): Steganography detection and extraction playbook. Use when analyzing images (LSB, PNG chunks, JPEG DCT, EXIF), audio (spectrogram, DTMF), files (polyglots, appended data, ADS), and text (whitespace, zero-width, homoglyphs) for hidden data.
