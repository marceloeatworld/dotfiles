# Main system configuration for ThinkPad P14s Gen 5 (AMD)
{ config, pkgs, ... }:

{
  # System hostname
  networking.hostName = "pop";

  # Enable flakes and nix command
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;

    # Build optimizations
    # max-jobs "auto" (=16) x cores 16 allowed up to 256 compile threads during
    # updates (heat, fans, laggy UI). One derivation at a time x 16 cores, plus
    # the nix-daemon CPUQuota below, bounds sustained heat and memory: two
    # parallel Hyprland/llama.cpp-sized builds next to a loaded desktop pushed
    # the machine into swap and froze it (2026-09-04). One big build already
    # saturates the CPU, so throughput barely changes.
    max-jobs = 1;
    cores = 16;
    builders-use-substitutes = true;
    keep-going = true;              # Continue building when one derivation fails
    fallback = true;                # Build from source if cache is down
    always-allow-substitutes = true; # Don't skip cache even when derivation says no

    # Download optimizations
    http-connections = 50;            # More parallel downloads (default 25)
    download-buffer-size = 134217728; # 128MB buffer (default 64MB)
    connect-timeout = 5;              # Fail fast on unreachable caches
    max-substitution-jobs = 32;       # More parallel substitutions (default 16)
    narinfo-cache-negative-ttl = 600; # Retry missing packages after 10min (default 1h)

    # Eval optimizations
    warn-dirty = false;
    eval-cache = true;

    # Binary caches
    substituters = [
      "https://cache.nixos.org"
      "https://hyprland.cachix.org"
      "https://nix-community.cachix.org"
    ];
    trusted-public-keys = [
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };

  # Thermal cap for builds: the daemon (and all builders under it) gets 10 of
  # 16 threads and yields to interactive work, so updates no longer pin the
  # CPU at 90C with the fans at max.
  nix.daemonCPUSchedPolicy = "batch";
  systemd.services.nix-daemon.serviceConfig.CPUQuota = "1000%";

  # Garbage collection is handled by nh clean (modules/system/nh.nix).
  nix.gc.automatic = false;

  # NOTE: allowUnfree is set in flake.nix (single source of truth)

  # System packages (minimal - user tools are in home-manager)
  environment.systemPackages = with pkgs; [
    git        # Required for flakes and system scripts
    usbutils   # lsusb - hardware debugging
    pciutils   # lspci - hardware debugging
    ethtool    # NIC driver/link diagnostics
    iw         # Modern WiFi diagnostics
    wirelesstools # Legacy WiFi diagnostics (iwconfig)
    wavemon    # Interactive WiFi signal/rate monitor
    iperf3     # LAN throughput testing
    mtr        # Latency and route diagnostics
    dnsutils   # dig/nslookup DNS diagnostics
    llama-cpp  # llama-server, llama-cli, etc. (used by llm script)
    # NOTE: vim/htop/neofetch removed - use nvim/btop/fastfetch via home-manager
    # NOTE: wget/curl removed - installed via home-manager (home.nix)

    # XDG/MIME infrastructure (required for file associations)
    desktop-file-utils  # update-desktop-database command
    shared-mime-info    # MIME type database
    xdg-utils           # xdg-open, xdg-mime, etc.

    # Flipper Zero - Official GUI for firmware updates, backups, file management
    qFlipper

    # Proxmark3 - RFID/NFC research client (Iceman/RRG fork, matches RDV4 firmware)
    proxmark3

    xauth               # X11 forwarding: ssh -X/-Y generates the X cookie
  ];

  # Enable nix-ld for running unpatched dynamic binaries
  programs.nix-ld.enable = true;

  # /bin/bash symlink for third-party scripts and hooks with a hardcoded
  # #!/bin/bash shebang. /bin is a symlink to usr/bin that the binsh snippet
  # owns: a file put in a real /bin directory makes that snippet fail on
  # "rmdir /.bin.tmp", so link into /usr/bin once binsh has run.
  system.activationScripts.binbash = {
    deps = [ "binsh" ];
    text = ''
      ln -sf ${pkgs.bash}/bin/bash /usr/bin/bash
    '';
  };

  # Documentation (keep man pages, skip expensive builds)
  documentation.enable = true;
  documentation.man.enable = true;
  documentation.nixos.enable = false;  # Skip NixOS manual build (use online docs)
  documentation.doc.enable = false;    # Skip /share/doc
  documentation.info.enable = false;   # Skip info pages

  # This value determines the NixOS release with which your system is compatible
  # DON'T CHANGE THIS unless you know what you're doing
  system.stateVersion = "25.05";
}
