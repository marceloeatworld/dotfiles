# Desktop entries for applications (Neovim, Ghidra, Security Tools, etc.)
{ pkgs, ... }:

let
  # Keep the laptop awake while AnyDesk runs: suspend drops client sessions.
  # The idle lock pauses the dim, screen-lock and battery-suspend hypridle
  # listeners (see hyprlock.nix);
  # the sleep lock blocks power-key suspend. Lid close still suspends on
  # purpose, so a laptop closed into a bag never stays awake.
  anydeskRunning = ''${pkgs.procps}/bin/pgrep -u "$UID" -x anydesk >/dev/null'';
  anydesk-keepawake = pkgs.writeShellScript "anydesk-keepawake" ''
    while true; do
      if ${anydeskRunning}; then
        ${pkgs.systemd}/bin/systemd-inhibit --what=idle:sleep --mode=block \
          --who=AnyDesk --why="AnyDesk client session" \
          ${pkgs.bash}/bin/bash -c 'while ${anydeskRunning}; do ${pkgs.coreutils}/bin/sleep 10; done'
      fi
      ${pkgs.coreutils}/bin/sleep 10
    done
  '';

  # Editor launcher for Neovim
  nvim-launcher = pkgs.writeShellScriptBin "nvim-launcher" ''
    # Launch Neovim in a new Ghostty window

    if [ -n "$1" ]; then
      # If file is provided, open it
      exec ghostty -e nvim "$@"
    else
      # Otherwise, just launch nvim
      exec ghostty -e nvim
    fi
  '';
in
{
  # Install the launcher script and applications
  home.packages = [
    nvim-launcher
    pkgs.rustdesk-flutter           # RustDesk remote desktop
    pkgs.anydesk                    # AnyDesk remote desktop (client support sessions)
    pkgs.thunderbird                # Mail reader (Google Takeout mbox archives)
    pkgs.popsicle                   # USB flasher (System76) - lightweight, GTK native
    pkgs.woeusb-ng                   # Windows USB flasher - for Windows ISO
    pkgs.ntfs3g                      # NTFS support - required by woeusb-ng
    pkgs.parted                      # Disk partitioning tool
    pkgs.exfatprogs                  # exFAT formatting (mkfs.exfat)
    pkgs.gparted                     # GUI disk partitioning
  ];

  # Desktop entries for desktop applications
  xdg.desktopEntries = {
    # Brave browser - explicit .desktop needed for MIME defaults (Firejail wrapper
    # doesn't propagate the upstream brave-browser.desktop to XDG search paths)
    brave-browser = {
      name = "Brave Web Browser";
      genericName = "Web Browser";
      comment = "Access the Internet";
      exec = "brave %U";
      icon = "brave-browser";
      terminal = false;
      type = "Application";
      categories = [ "Network" "WebBrowser" ];
      mimeType = [
        "text/html"
        "application/xhtml+xml"
        "x-scheme-handler/http"
        "x-scheme-handler/https"
        "x-scheme-handler/about"
        "x-scheme-handler/unknown"
      ];
      actions = {
        "new-window" = { name = "New Window"; exec = "brave"; };
        "new-private-window" = { name = "New Private Window"; exec = "brave --incognito"; };
      };
    };

    # Neovim with custom launcher
    nvim = {
      name = "Neovim";
      genericName = "Text Editor";
      comment = "Edit text files";
      exec = "nvim-launcher %F";
      icon = "nvim";
      terminal = false;
      type = "Application";
      categories = [ "Utility" "TextEditor" ];
      mimeType = [
        "text/english"
        "text/plain"
        "text/x-makefile"
        "text/x-c++hdr"
        "text/x-c++src"
        "text/x-chdr"
        "text/x-csrc"
        "text/x-java"
        "text/x-moc"
        "text/x-pascal"
        "text/x-tcl"
        "text/x-tex"
        "application/x-shellscript"
        "text/x-c"
        "text/x-c++"
      ];
    };

    # Ghidra - Software Reverse Engineering
    ghidra = {
      name = "Ghidra";
      genericName = "Reverse Engineering";
      comment = "NSA Software Reverse Engineering Suite";
      exec = "ghidra";  # Uses Firejail wrapper from security.nix
      icon = "ghidra";
      terminal = false;
      type = "Application";
      categories = [ "Development" "System" ];
    };

    # Wireshark - Network Protocol Analyzer
    wireshark = {
      name = "Wireshark";
      genericName = "Network Analyzer";
      comment = "Network traffic analyzer and packet sniffer";
      exec = "wireshark";  # Uses Firejail wrapper from security.nix
      icon = "wireshark";
      terminal = false;
      type = "Application";
      categories = [ "Network" "Security" ];
    };

    # GIMP 3 - Force single entry
    gimp = {
      name = "GIMP 3 (PhotoGIMP)";
      genericName = "Image Editor";
      comment = "Create images and edit photographs (Photoshop-like interface)";
      exec = "gimp %U";  # Uses Firejail wrapper from security.nix
      icon = "gimp";
      terminal = false;
      type = "Application";
      categories = [ "Graphics" "2DGraphics" "RasterGraphics" ];
      mimeType = [
        "image/bmp"
        "image/g3fax"
        "image/gif"
        "image/x-fits"
        "image/x-pcx"
        "image/x-portable-anymap"
        "image/x-portable-bitmap"
        "image/x-portable-graymap"
        "image/x-portable-pixmap"
        "image/x-psd"
        "image/x-sgi"
        "image/x-tga"
        "image/x-xbitmap"
        "image/x-xwindowdump"
        "image/x-xcf"
        "image/x-compressed-xcf"
        "image/x-gimp-gbr"
        "image/x-gimp-pat"
        "image/x-gimp-gih"
        "image/tiff"
        "image/jpeg"
        "image/x-psp"
        "image/png"
        "image/x-icon"
        "image/x-xpixmap"
        "image/x-exr"
        "image/webp"
        "image/x-webp"
        "image/heif"
        "image/heic"
        "image/svg+xml"
        "image/x-wmf"
        "image/jp2"
        "image/x-xcursor"
      ];
    };

    # === SECURITY TOOLS ===

    # Kismet - Wireless Network Detector
    kismet = {
      name = "Kismet";
      genericName = "Wireless Network Detector";
      comment = "Wireless network detector, sniffer, and intrusion detection system";
      exec = "ghostty -e sudo kismet";
      icon = "kismet";
      terminal = false;
      type = "Application";
      categories = [ "Network" "Security" ];
    };

    # Hashcat - GPU Password Cracker
    hashcat = {
      name = "Hashcat";
      genericName = "Password Recovery";
      comment = "Advanced GPU-accelerated password recovery tool";
      exec = "ghostty --wait-after-command -e hashcat --help";
      icon = "dialog-password";
      terminal = false;
      type = "Application";
      categories = [ "System" "Security" ];
    };

    # Aircrack-ng Suite
    aircrack-ng = {
      name = "Aircrack-ng";
      genericName = "WiFi Security Auditing";
      comment = "Complete suite of tools to assess WiFi network security";
      exec = "ghostty --wait-after-command -e aircrack-ng --help";
      icon = "network-wireless";
      terminal = false;
      type = "Application";
      categories = [ "Network" "Security" ];
    };

    # Wifite2 - Automated WiFi Auditing
    wifite = {
      name = "Wifite2";
      genericName = "Automated WiFi Auditing";
      comment = "Automated wireless attack tool for WEP/WPA/WPS";
      exec = "ghostty --wait-after-command -e sudo wifite --help";
      icon = "network-wireless-signal-excellent";
      terminal = false;
      type = "Application";
      categories = [ "Network" "Security" ];
    };

    # Bettercap - MITM Framework
    bettercap = {
      name = "Bettercap";
      genericName = "Network Attack Framework";
      comment = "Complete, modular, portable MITM framework";
      exec = "ghostty --wait-after-command -e sudo bettercap --help";
      icon = "network-wired";
      terminal = false;
      type = "Application";
      categories = [ "Network" "Security" ];
    };

    # SQLMap - SQL Injection Tool
    sqlmap = {
      name = "SQLMap";
      genericName = "SQL Injection Testing";
      comment = "Automatic SQL injection and database takeover tool";
      exec = "ghostty --wait-after-command -e sqlmap --help";
      icon = "database";
      terminal = false;
      type = "Application";
      categories = [ "Network" "Security" "Development" ];
    };

    # Nikto - Web Scanner
    nikto = {
      name = "Nikto";
      genericName = "Web Server Scanner";
      comment = "Web server vulnerability scanner";
      exec = "ghostty --wait-after-command -e nikto --help";
      icon = "web-browser";
      terminal = false;
      type = "Application";
      categories = [ "Network" "Security" ];
    };

    # John the Ripper
    john = {
      name = "John the Ripper";
      genericName = "Password Cracker";
      comment = "Fast password cracker for various hash types";
      exec = "ghostty -e john";
      icon = "dialog-password";
      terminal = false;
      type = "Application";
      categories = [ "System" "Security" ];
    };

    # === MEDIA TOOLS ===

    # Flowblade - Video Editor
    flowblade = {
      name = "Flowblade";
      genericName = "Video Editor";
      comment = "Multitrack non-linear video editor";
      exec = "${pkgs.flowblade}/bin/flowblade";
      icon = "flowblade";
      terminal = false;
      type = "Application";
      categories = [ "AudioVideo" "Video" "AudioVideoEditing" ];
      mimeType = [
        "video/mp4"
        "video/x-matroska"
        "video/webm"
        "video/avi"
        "video/x-msvideo"
        "video/quicktime"
        "video/mpeg"
      ];
    };

    # === SYSTEM TOOLS ===

    # Popsicle - USB Flasher
    popsicle = {
      name = "Popsicle";
      genericName = "USB Flasher";
      comment = "Flash multiple USB drives in parallel (System76)";
      exec = "${pkgs.popsicle}/bin/popsicle-gtk";
      icon = "usb-creator";
      terminal = false;
      type = "Application";
      categories = [ "System" "Utility" ];
    };
  };

  # NOTE: MIME types are centralized in ../config/mimeapps.nix

  systemd.user.services.anydesk-keepawake = {
    Unit = {
      Description = "Block idle and sleep while AnyDesk is running";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${anydesk-keepawake}";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };
}
