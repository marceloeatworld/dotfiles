{
  description = "NixOS configuration for ThinkPad P14s Gen 5 (AMD) with Hyprland";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Pinned nixpkgs for llama-cpp build chain. Decouples llama.cpp from
    # `nix flake update` so the system rebuild never recompiles it. Bump
    # manually with `update-llama` when a fresh build is wanted.
    nixpkgs-llama.url = "github:NixOS/nixpkgs/549bd84d6279f9852cae6225e372cc67fb91a4c1";

    # Temporary pin for packages broken by the nixos-unstable f4a03c0
    # (2026-11-07) bump. This is the previous generation's nixpkgs (cached):
    #   - strix: upstream pins openai <3 and openai-agents <0.20; nixpkgs
    #     moved to openai 3.14.
    # (rustdesk-flutter was pinned here too until Hydra built 1.5.0 again.)
    # Drop the overlay once fixed upstream, then the input.
    nixpkgs-prev.url = "github:NixOS/nixpkgs/1d060086d60cb76a40cf37109f979d88a5bd6396";

    # Tracks home-manager master. nixos-unstable has rolled to 26.11, so the
    # two currently match; the release check stays disabled in
    # modules/home/home.nix because master bumps its version first at every
    # release cycle and the skew warning would return.
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Hyprland official flake, pinned to master. Restored 2026-07-17: the
    # nixpkgs 0.55.4 release has a use-after-free on monitor replug (stale
    # window->monitor pointer, crash in damageMonitor/isMirror on click),
    # hit daily via the HDMI switch. Master carries the hardening fixes
    # (#14893, #15035, #15242, #15234); no release ships them yet.
    hyprland.url = "github:hyprwm/Hyprland";

    # No plugin flake input: hyprfocus (removed 2026-07-08, repeated SEGV in
    # libhyprfocus.so) and hyprexpo (SEGV on AMD iGPU) both crashed sessions.
    # Plugins stay out until upstream stabilizes.

    # jail.nix - bubblewrap sandbox engine behind the jailed-* agent wrappers.
    # Zero flake inputs. Replaces andersonjoseph/jailed-agents, which was a
    # thin layer over jail.nix and pulled the numtide stack (flake-utils,
    # llm-agents.nix, blueprint, bun2nix, treefmt-nix) into the lock.
    jail-nix.url = "sourcehut:~alexdavid/jail.nix";

    # Hyprshutdown - Graceful shutdown utility for Hyprland
    hyprshutdown.url = "github:hyprwm/hyprshutdown";

    # sops-nix - Encrypted secrets management (age)
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # nix-index-database - prebuilt nix-index DB so `comma` / `,` and
    # command-not-found work without generating the index locally.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  outputs = { self, nixpkgs, nixpkgs-llama, nixpkgs-prev, home-manager, nixos-hardware, disko, hyprland, hyprshutdown, sops-nix, ... } @ inputs:
    let
      system = "x86_64-linux";

      # Pinned nixpkgs snapshot used solely for llama-cpp build inputs.
      # Keeps the llama.cpp derivation hash stable across `nix flake update`.
      pkgsLlama = import nixpkgs-llama {
        inherit system;
        config.allowUnfree = true;
      };

      # Previous generation's nixpkgs, for packages the current snapshot
      # breaks (see the nixpkgs-prev input comment).
      pkgsPrev = import nixpkgs-prev {
        inherit system;
        config.allowUnfree = true;
      };

      # Shared overlays (used by both pkgs and nixpkgs.overlays)
      sharedOverlays = [
        # Temporary Python package fix for the current nixos-unstable snapshot.
        # Keep this grouped so it is easy to drop once nixpkgs catches up.
        (final: prev: {
          pythonPackagesExtensions = (prev.pythonPackagesExtensions or [ ]) ++ [
            (python-final: python-prev: {
              # Not in nixpkgs yet; used by the Waybar wallet script.
              embit = python-final.buildPythonPackage rec {
                pname = "embit";
                version = "0.8.0";
                pyproject = true;

                src = prev.fetchPypi {
                  inherit pname version;
                  hash = "sha256-i/SxAHPGdAA3DOUj+xbwNf51n2/dmHxXm9zCaNde13A=";
                };

                build-system = [
                  python-final.setuptools
                ];

                pythonImportsCheck = [ "embit" ];

                meta = {
                  description = "Minimal Bitcoin library for MicroPython and Python 3";
                  homepage = "https://embit.rocks/";
                  license = prev.lib.licenses.mit;
                };
              };

              # Upstream breakage: androguard's test-only dependency pyqt5 fails
              # to build on Python 3.14. jadx -> quark-engine -> androguard.
              androguard = python-prev.androguard.overridePythonAttrs {
                doCheck = false;
              };

              # Upstream breakage: nixpkgs bumped mcp to 2.x and marked
              # fastmcp-slim broken (requires mcp < 2). mcp-nixos -> fastmcp
              # -> fastmcp-slim. Build against the kept mcp_1 (1.29.0) instead.
              fastmcp-slim = python-prev.fastmcp-slim.override {
                mcp = python-final.mcp_1;
              };

              # Upstream breakage: mcp_1 1.30.0 added an `issuer` field to
              # OAuthClientInformationFull, so one fastmcp snapshot test no
              # longer matches. Only hit here because fastmcp builds against
              # mcp_1 (override above).
              fastmcp = python-prev.fastmcp.overridePythonAttrs (old: {
                disabledTests = (old.disabledTests or [ ]) ++ [
                  "test_storage_data_structure"
                ];
              });

              # Upstream breakage: openai 3.63 moved to httpx2, and one
              # langchain-openai test still passes an httpx.Timeout, which
              # httpx2 rejects. skillspector -> langchain-openai.
              langchain-openai = python-prev.langchain-openai.overridePythonAttrs (old: {
                disabledTests = (old.disabledTests or [ ]) ++ [
                  "test_openai_client_caching"
                ];
              });
            })
          ];
        })
        # Upstream breakage: soapyuhd fails to compile against uhd 4.11
        # (UHDSoapyRxStream is abstract: get_stream_info is pure virtual).
        # Fix pending in nixpkgs PR #568744. Build SDR++ against the SoapySDR
        # plugin set without the USRP module; no USRP hardware here. Drop once
        # the PR lands on nixos-unstable.
        (final: prev: {
          sdrpp = prev.sdrpp.override {
            soapysdr-with-plugins = prev.soapysdr-with-plugins.override {
              soapyuhd = prev.emptyDirectory;
            };
          };
        })
        # Upstream breakage: patchelf 0.19.2 (nixpkgs PR #569010) corrupts the
        # prebuilt ARM toolchain; every binary segfaults in ld.so, so proxmark3
        # fails to build its firmware. Patch it with patchelf 0.15.2, as nixpkgs
        # PR #575979 does for CUDA. Drop once the revert (nixpkgs PR #574271)
        # lands on nixos-unstable.
        (final: prev: {
          gcc-arm-embedded-15 = prev.gcc-arm-embedded-15.overrideAttrs (old: {
            nativeBuildInputs = [
              (prev.patchelf.overrideAttrs (finalAttrs: _: {
                version = "0.15.2";
                src = prev.fetchurl {
                  url = "https://github.com/NixOS/patchelf/releases/download/${finalAttrs.version}/patchelf-${finalAttrs.version}.tar.bz2";
                  hash = "sha256-F3RfVkFZyOIo/EEtplogSLhGxLa0Igt3y/IkFuAvLXw=";
                };
              }))
            ] ++ (old.nativeBuildInputs or [ ]);
          });
        })
        # Upstream breakage: the by-name uefi-firmware-parser renames pname, but
        # the Python distribution is uefi_firmware, so pythonMetadataCheckPhase
        # finds no metadata and binwalk fails to build. Skip that check. Drop
        # once nixos-unstable fixes pkgs/by-name/ue/uefi-firmware-parser.
        (final: prev: {
          uefi-firmware-parser = prev.uefi-firmware-parser.overrideAttrs {
            dontCheckPythonMetadata = true;
          };
        })
        # VS Code Latest - Always use the latest version from Microsoft
        # Update: overlays/vscode-latest.nix (version + sha256)
        (final: prev:
          let
            vscodeInfo = import ./overlays/vscode-latest.nix {
              inherit (prev) fetchurl vscode libxtst libjpeg8 pipewire libei;
            };
          in
          {
            vscode = vscodeInfo;
            vscode-fhs = vscodeInfo.fhs;
          })
        # Claude Code Latest - Always use latest from npm (official Anthropic source)
        # Update: overlays/claude-code-latest.nix (version + hash)
        (final: prev: {
          claude-code = import ./overlays/claude-code-latest.nix {
            inherit (prev) fetchurl claude-code patchelf glibc stdenv;
          };
        })
        # llama.cpp Latest - Local LLM inference with ROCm + native optimizations
        # Build inputs come from the pinned nixpkgs-llama snapshot so the
        # derivation hash stays stable when the main nixpkgs is bumped.
        # Update: overlays/llama-cpp-latest.nix (version + hash).
        (final: prev: {
          llama-cpp = import ./overlays/llama-cpp-latest.nix {
            inherit (pkgsLlama) llama-cpp fetchFromGitHub fetchNpmDeps;
          };
          # whisper-cpp links the system llama-cpp and requires the version
          # its nixpkgs revision ships (1.9.5 needs llama 0.6.0; the pinned
          # build reports 0.4.0-dev). Keep it on stock llama-cpp so whisper-cpp,
          # ffmpeg-full and kdenlive substitute from cache.nixos.org.
          whisper-cpp = prev.whisper-cpp.override { llama-cpp = prev.llama-cpp; };
        })
        # OpenCode Latest - AI coding agent from prebuilt binary (Bun SEA)
        # Update: overlays/opencode-latest.nix (version + sha256)
        (final: prev: {
          opencode = import ./overlays/opencode-latest.nix {
            inherit (prev) fetchurl opencode patchelf glibc stdenv;
          };
        })
        # ForgeCode Latest - AI coding harness from prebuilt binary (musl static)
        # Update: overlays/forgecode-latest.nix (version + sha256)
        (final: prev: {
          forgecode = import ./overlays/forgecode-latest.nix {
            inherit (prev) lib fetchurl stdenv;
          };
        })
        # Codex Latest - OpenAI coding agent from prebuilt binary (musl static)
        # Update: overlays/codex-latest.nix (version + sha256)
        (final: prev: {
          codex = import ./overlays/codex-latest.nix {
            inherit (prev) lib fetchurl stdenv;
          };
        })
        # Antigravity CLI Latest - Google terminal agent (agy, successor of
        # Gemini CLI) from the upstream glibc binary
        # Update: overlays/antigravity-cli-latest.nix (version + buildId + hash)
        (final: prev: {
          antigravity-cli = import ./overlays/antigravity-cli-latest.nix {
            inherit (prev) lib fetchurl stdenv autoPatchelfHook;
          };
        })
        # Brave Latest - removed from nixpkgs 2026-11-03 (no committers among
        # its maintainers); repackaged locally from the upstream .deb.
        # Update: overlays/brave-latest.nix (version + sha256)
        (final: prev: {
          brave = prev.callPackage ./overlays/brave-latest.nix { };
        })
        # Yaru theme - removed from nixpkgs 2026-07-22 (gtk-engine-murrine
        # cleanup); restored locally without the GTK 2 murrine propagation.
        # All 7 config.theme presets use Yaru GTK/icon theme names.
        (final: prev: {
          yaru-theme = prev.callPackage ./overlays/yaru-theme.nix { };
        })
        # Pinned analysis and game-modding tools absent from nixpkgs.
        (final: prev: {
          siglens = prev.callPackage ./overlays/siglens.nix { };
          universal-modder = prev.callPackage ./overlays/universal-modder.nix { };
          rea = prev.callPackage ./overlays/rea.nix { };
        })
        # Security agents built from pinned upstream tags (not in nixpkgs).
        # Update: bump version + hash in overlays/skillspector.nix, overlays/strix.nix
        (final: prev: {
          skillspector = prev.callPackage ./overlays/skillspector.nix { };
          # Strix pins openai <3; built against nixpkgs-prev (openai 2.x)
          # until upstream accepts openai 3.
          strix = pkgsPrev.callPackage ./overlays/strix.nix { };
        })
        # RunPod CLI - Prebuilt static Go binary, manages GPU workloads
        # Update: overlays/runpodctl-latest.nix (version + sha256)
        (final: prev: {
          runpodctl = prev.callPackage ./overlays/runpodctl-latest.nix { };
        })
        # BytePlus Ark CLI - Prebuilt static Go binary, ModelArk from the terminal
        # Update: overlays/arkcli-latest.nix (version + sha256)
        (final: prev: {
          arkcli = prev.callPackage ./overlays/arkcli-latest.nix { };
        })
        # Laravel CLI - Prebuilt musl static Rust binary, Laravel PHP and Rust apps
        # Update: overlays/laravel-cli-latest.nix (version + sha256)
        (final: prev: {
          laravel-cli = prev.callPackage ./overlays/laravel-cli-latest.nix { };
        })
        # Betterleaks - Prebuilt static Go binary, secrets scanner (nixpkgs has v1)
        # Update: overlays/betterleaks-latest.nix (version + sha256)
        (final: prev: {
          betterleaks = prev.callPackage ./overlays/betterleaks-latest.nix { };
        })
        # pnpm Latest - Fast Node package manager from the npm tarball, wrapped
        # around system nodejs-slim_22 so process.version matches the host Node.
        # Update: overlays/pnpm-latest.nix (version + sha256)
        # Pinned to v10.x; v11 broke nixpkgs pnpmConfigHook (see overlay header).
        (final: prev: {
          pnpm = import ./overlays/pnpm-latest.nix {
            inherit (prev) lib fetchurl stdenv nodejs-slim_22 makeWrapper;
          };
        })
        # Waybar comes from nixpkgs (0.16.0+, which has the Hyprland Lua IPC
        # dispatch fix). The former overlays/waybar-latest.nix master pin carried
        # two local patches that upstream does not have (dropped 2026-12-10):
        #   - privacy.cpp: subscribe to GeoClue only when a "location" item is
        #     configured (fixed a SIGSEGV in locationTimeout()).
        #   - network.cpp: log "nl80211: get_station error" at debug, not warn
        #     (ath11k EBUSY/EIO flooded the user journal).
        # If either returns, restore them as a postPatch overrideAttrs overlay.
        #
        # Hyprland e165e36 (2026-12-25) made `systeminfo` compact: the
        # "configProvider: lua" line became "CFG:lua ...". Waybar 0.16.0 only
        # knows the old line, falls back to the legacy dispatch protocol, and
        # workspace clicks fail on the Lua config. Accept both spellings.
        # Drop once Waybar detects the compact format upstream.
        (final: prev: {
          waybar = prev.waybar.overrideAttrs (old: {
            postPatch = (old.postPatch or "") + ''
              substituteInPlace src/modules/hyprland/backend.cpp \
                --replace-fail 'luaProto = isLuaConfigProvider(getSocket1Reply("systeminfo"));' \
                               'const std::string systemInfo = getSocket1Reply("systeminfo"); luaProto = isLuaConfigProvider(systemInfo) || systemInfo.find("CFG:lua") != std::string::npos;'
            '';
          });
        })
        # ROCm 10.x (TheRock) - AMD's prebuilt ROCm Core SDK with native
        # gfx1103 (Radeon 780M) support; nixpkgs rocmPackages is still 7.2.x.
        # Built from the pinned nixpkgs-llama snapshot so `nix flake update`
        # never re-unpacks and re-patches the 11 GB tree; it only rebuilds
        # when the nixpkgs-llama revision above is changed by hand.
        # Update: overlays/rocm-therock.nix (version + hash)
        (final: prev: {
          rocm-therock = pkgsLlama.callPackage ./overlays/rocm-therock.nix { };
        })
      ];

      # Common special args passed to all modules
      hyprlandPackages =
        let
          # Unmodified packages from the Hyprland flake. Any override here
          # changes the derivation hash and defeats hyprland.cachix.org,
          # forcing Hyprland + portal + guiutils to recompile from source on
          # every flake update. Keep these stock so binaries substitute.
          hyprland = inputs.hyprland.packages.${system}.hyprland;

          xdg-desktop-portal-hyprland = inputs.hyprland.packages.${system}.xdg-desktop-portal-hyprland;
        in
        {
          inherit
            hyprland
            xdg-desktop-portal-hyprland
            ;
        };

      specialArgs = {
        inherit inputs hyprlandPackages;
      };
    in
    {
      # NixOS configuration
      nixosConfigurations.pop = nixpkgs.lib.nixosSystem {
        inherit specialArgs;

        modules = [
          # Configure nixpkgs for this system
          {
            nixpkgs.hostPlatform = system;
            nixpkgs.config.allowUnfree = true;
            nixpkgs.config.android_sdk.accept_license = true;
            # xsane (modules/system/scanner.nix) pulls gtk2 via sane-frontends.
            # nixpkgs flags gtk2 as broken ahead of its removal in NixOS 27.05;
            # keep evaluating it until xsane has a gtk3 replacement.
            nixpkgs.config.problems.handlers."gtk+".broken = "ignore";
            nixpkgs.overlays = sharedOverlays;
          }

          # Disko for declarative disk partitioning
          disko.nixosModules.disko
          ./hosts/thinkpad/disko-config.nix

          # Hardware configuration
          ./hosts/thinkpad/hardware-configuration.nix

          # Official ThinkPad P14s Gen 5 AMD hardware profile
          nixos-hardware.nixosModules.lenovo-thinkpad-p14s-amd-gen5

          # Main configuration
          ./hosts/thinkpad/configuration.nix

          # System modules
          ./modules/system/boot.nix
          ./modules/system/networking.nix
          ./modules/system/hyprland.nix
          ./modules/system/sound.nix
          ./modules/system/locale.nix
          ./modules/system/users.nix
          ./modules/system/security.nix
          ./modules/system/brave-policies.nix # Brave default search engine (SearXNG) via Chromium policy
          ./modules/system/services.nix
          ./modules/system/llama-cpp.nix
          ./modules/system/postgresql.nix # Local PostgreSQL 18 for Medusa development
          ./modules/system/virtualisation.nix
          ./modules/system/btrfs.nix
          ./modules/system/amd-optimizations.nix # AMD Ryzen 7 PRO 8840HS + Radeon 780M
          ./modules/system/fonts.nix # System-wide fonts (REQUIRED for Hyprland/Wayland)
          ./modules/system/vpn-dns-switch.nix # Automatic DNS switching (dnscrypt-proxy <-> Proton VPN) + captive portal
          ./modules/system/ddcutil.nix # DDC/CI support for external monitor brightness control
          ./modules/system/sunxi-fel.nix # Allwinner FEL USB access for sunxi-fel without sudo (PocketCHIP)
          ./modules/system/smartcard.nix # pcscd for the Cartao de Cidadao USB reader
          ./modules/system/scanner.nix # SANE support for the Canon CanoScan LiDE 400
          ./modules/system/security-tools.nix # Security audit tools (nmap, wireshark, aircrack-ng, hashcat)
          ./modules/system/nh.nix # NH - Modern Nix Helper
          ./modules/system/performance.nix # Zram, ananicy-cpp, earlyoom, gamemode
          ./modules/system/steam.nix # Steam + Proton, MangoHud 60 FPS cap

          # Home Manager
          home-manager.nixosModules.home-manager
          ({ pkgs, ... }: {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.users.marcelo = import ./modules/home/home.nix;
            home-manager.extraSpecialArgs = specialArgs;
            home-manager.backupCommand = pkgs.writeShellScript "home-manager-backup-existing-file" ''
              set -eu

              if [ "$#" -eq 0 ]; then
                exit 0
              fi

              target="$1"
              stamp="$(${pkgs.coreutils}/bin/date +%Y%m%d-%H%M%S)"
              backup="$target.hm-backup-$stamp"
              n=0

              while [ -e "$backup" ]; do
                n=$((n + 1))
                backup="$target.hm-backup-$stamp-$n"
              done

              ${pkgs.coreutils}/bin/mv "$target" "$backup"
              echo "Backed up $target to $backup" >&2
            '';
          })
        ];
      };
    };
}
