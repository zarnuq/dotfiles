{ config, pkgs, lib, ... }:

{
  imports = [ ./default.nix ];

  home.username = "miles";
  home.homeDirectory = "/home/miles";
  home.stateVersion = "26.05";
  home.sessionVariables = {
    XDG_DATA_DIRS = "/usr/local/share:/usr/share:$HOME/.nix-profile/share";
  };

  programs.home-manager.enable = true;
  home.packages = with pkgs; [

    # nix itself: this standalone (single-user) install keeps `nix` in
    # ~/.nix-profile, but home-manager manages that same profile and rebuilds
    # it from home.packages on every switch — so an undeclared `nix` gets
    # wiped, leaving `nix: command not found`. Declaring it here makes
    # home-manager-path provide the CLI, so it survives switches.
    nix
    # node ships npm + npx (Doc Works builds and tests with it). Pinned to the
    # major so a channel bump doesn't move the runtime under a project.
    nodejs_24
    kubectl
    opentofu
    kubernetes-helm
    cilium-cli
    fluxcd
    sops
    age
    chromium
    obscura
    claude-code
    vscode
    termius
    firefox-bin
    signal-desktop
    tealdeer
    caligula
    codex
    mistral-vibe
    ansible
    obsidian
    ydotool
    wf-recorder
    nemo
    matugen # theme-set: wallpaper -> palette (only its --json output is used)
    python314Packages.python-openstackclient

    (texlive.combine {
      inherit (texlive) scheme-medium latexmk;
    })

    (python3.withPackages (ps: (with ps; [
      virtualenv
      pip
    ]) ++ config.my.cyberPythonLibs))
    pipx

  ];

  # proton-ge-bin's default output is a bare file, so it can't go in
  # home.packages (buildEnv can't merge a file). Steam is the system Portage
  # package; symlink the steamcompattool output into its compatibilitytools.d.
  home.file.".local/share/Steam/compatibilitytools.d/GE-Proton10-34".source =
    pkgs.proton-ge-bin.steamcompattool;
}
