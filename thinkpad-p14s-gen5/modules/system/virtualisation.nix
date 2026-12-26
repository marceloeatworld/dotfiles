# Virtualisation configuration
# Optimized for near-native Windows VM performance on AMD Ryzen 7 PRO 8840HS
{ config, lib, pkgs, ... }:

let
  # Libvirt hook: auto-optimize host when VM starts/stops
  # - Switches CPU governor to performance while a guest is starting/running
  # - Restores TLP afterward so EPP/platform/boost settings return to normal
  # - Intentionally does not manage hugepages; that proved brittle on this host
  qemu-hook = pkgs.writeShellScript "qemu-hook" ''
    VM_NAME="$1"
    ACTION="$2"
    SUBACTION="$3"

    CPUPOWER="${config.boot.kernelPackages.cpupower}/bin/cpupower"
    TLP="${pkgs.tlp}/bin/tlp"

    case "$ACTION" in
      prepare)
        [ "$SUBACTION" = "begin" ] || exit 0

        # Performance governor: ensure VM gets full clock speeds
        $CPUPOWER frequency-set -g performance > /dev/null 2>&1 || true
        ;;
      stopped|release)
        [ "$SUBACTION" = "end" ] || exit 0

        # Restore the active TLP profile (governor, EPP, platform profile, boost).
        $TLP start > /dev/null 2>&1 || $CPUPOWER frequency-set -g powersave > /dev/null 2>&1 || true
        ;;
    esac
  '';
in
{
  # Podman (rootless Docker alternative)
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;      # Provides 'docker' command alias (shim calls podman)
    # No Docker daemon/socket is used on this host. Tools that need the Docker
    # API use the rootless Podman socket through DOCKER_HOST from Home Manager.
    dockerSocket.enable = false;
    defaultNetwork.settings.dns_enabled = true;  # DNS resolution between containers
    autoPrune = {
      enable = true;
      dates = "weekly";
      # --all removes every image unused by a container, not just dangling
      # layers; the default let 127GB of old build images pile up.
      flags = [ "--all" ];
    };
  };

  # Resolve unqualified image names against Docker Hub, as Docker does. Without
  # it Podman refuses any `FROM name:tag` that has no entry in the shortnames
  # alias list (Harbor's gogost/gost sidecar, most benchmark Dockerfiles).
  virtualisation.containers.registries.settings.unqualified-search-registries = [ "docker.io" ];

  # Per-container CPU cap (CPUQuota on libpod-*.scope) lives in
  # modules/home/programs/development.nix; /etc/systemd/user is a symlink
  # managed by the systemd module, so it cannot be extended from here.

  systemd.services.podman-prune.serviceConfig = {
    Nice = 10;
    IOSchedulingClass = "idle";
  };

  # KVM/QEMU with virt-manager
  virtualisation.libvirtd = {
    enable = true;
    onBoot = "ignore";  # Don't auto-restore VMs on boot
    onShutdown = "shutdown";  # Cleanly shutdown VMs on host poweroff
    # Exit when idle for 2 min (no client connection, no running VM).
    # Paired with the wantedBy override below for full lazy loading.
    extraOptions = [ "--timeout" "120" ];
    qemu = {
      package = pkgs.qemu_kvm;
      runAsRoot = false;
      swtpm.enable = true;  # TPM emulation for Windows 11
      # OVMF (UEFI/Secure Boot) available by default in NixOS 25.11+
      vhostUserPackages = [ pkgs.virtiofsd ];  # VirtioFS for shared folders
    };
  };

  # Deploy libvirt hook via NixOS module (scripts go to /var/lib/libvirt/hooks/qemu.d/)
  virtualisation.libvirtd.hooks.qemu."10-vm-optimize" = qemu-hook;

  # Spice USB redirection (for USB passthrough to VMs)
  virtualisation.spiceUSBRedirection.enable = true;

  # Virt-manager for GUI VM management
  programs.virt-manager.enable = true;

  # Additional packages for VM management
  environment.systemPackages = with pkgs; [
    spice-gtk        # SPICE client (better clipboard, USB redirection)
    virtio-win       # VirtIO drivers ISO for Windows (better performance)
    slirp4netns      # User-mode networking for rootless Podman containers
    virt-viewer      # Dedicated SPICE viewer (better perf than virt-manager built-in)
    hwloc            # CPU topology visualization (lstopo)
  ];

  # AppImage support (NixOS 24.11+)
  programs.appimage = {
    enable = true;
    binfmt = false;  # Require explicit appimage-run instead of auto-executing AppImages
  };

  # Allow QEMU to lock guest RAM (required when runAsRoot = false)
  # PAM limits for user sessions, systemd override for the libvirtd service
  security.pam.loginLimits = [
    { domain = "@libvirtd"; type = "soft"; item = "memlock"; value = "unlimited"; }
    { domain = "@libvirtd"; type = "hard"; item = "memlock"; value = "unlimited"; }
  ];
  systemd.services.libvirtd.serviceConfig.LimitMEMLOCK = "infinity";

  # Lazy-load libvirtd: not started at boot; libvirtd.socket starts it on the
  # first virsh/virt-manager connection, and --timeout above stops it again.
  # libvirt-guests with onBoot = "ignore" never contacts the daemon at boot.
  systemd.services.libvirtd.wantedBy = lib.mkForce [ ];

  # KVM module options
  # NOTE: boot.extraModprobeConfig also set in networking.nix (cfg80211 regdom) - NixOS merges strings
  boot.extraModprobeConfig = ''
    options kvm_amd nested=1
    options kvm ignore_msrs=1
    options kvm report_ignored_msrs=0
  '';
}
