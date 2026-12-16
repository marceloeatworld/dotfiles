# Steam + Proton on the Radeon 780M (RADV).
#
# Self-contained: remove the import in flake.nix to uninstall; games and the
# client state live in ~/.local/share/Steam.
#
# Already provided elsewhere and reused here:
# - 32-bit Mesa/RADV: modules/system/hyprland.nix, amd-optimizations.nix
# - GameMode + gamescope: modules/system/performance.nix
{ pkgs, ... }:

{
  programs.steam = {
    enable = true;

    # MangoHud runs as a Vulkan layer in every game Steam launches (Proton
    # games are all Vulkan through DXVK/VKD3D), so no per-game launch option
    # is needed.
    # - fps_limit=60: the internal panel is 60 Hz. Frames above that are never
    #   shown and only cost heat and fan noise on the iGPU.
    # - no_display: overlay starts hidden; Right Shift + F12 shows FPS and
    #   CPU/GPU temperatures.
    package = pkgs.steam.override {
      extraEnv = {
        MANGOHUD = "1";
        MANGOHUD_CONFIG = "fps_limit=60,no_display,cpu_temp,gpu_temp";
      };
    };

    # Visible inside the Steam FHS environment. gamescope is for per-game FSR
    # upscaling, e.g. launch option:
    #   gamescope -w 1280 -h 800 -W 1920 -H 1200 -F fsr -f -- %command%
    extraPackages = with pkgs; [
      mangohud
      gamescope
    ];
  };
}
