{ config, pkgs, lib, ... }:

{
  # Merged into home.nix's python3.withPackages (one env avoids a bin/python3 collision).
  options.my.cyberPythonLibs = lib.mkOption {
    type = with lib.types; listOf package;
    default = with pkgs.python3Packages; [
      # AD / SMB / WinRM
      termcolor
      aiohttp
      tabulate
      impacket
      pywinrm
      ldap3
      pyasn1
      # workshop reqs (~/Workshops requirements.txt)
      pyyaml
      pycdlib
      lxml
      xmljson
      passlib
      jmespath
      jsonschema
      netaddr
      # HTTP / web
      requests
      httpx
      beautifulsoup4
      xmltodict
      flask
      websocket-client
      # crypto
      cryptography
      pycryptodome
      pyopenssl
      asn1crypto
      # network / recon
      dnspython
      scapy
      paramiko
      python-nmap
      shodan
      # exploit dev / binary
      pwntools
      pefile
      capstone
      ropper
      angr                    # symbolic execution
      # CTF crypto / solving
      z3-solver
      gmpy2
      sympy
      # output / TUI
      rich
      colorama
      pymongo
      opencv-python
    ];
  };

  # Most pentest tools now come from Kali packages via kbinbox (~/.config/kbinbox/cyber.conf,
  # `kbinboxctl switch`), which put their commands ahead of this profile on PATH.
  # What stays here is not packaged by Kali, or is a general utility.
  config.home.packages = with pkgs; [

    # UTILITIES
    bluez                     # bluetooth stack and tools
    inetutils                 # provides telnet, ftp, etc.
    nfs-utils
    zip
    remmina
    yt-dlp
  ];
}
