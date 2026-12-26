# Betterleaks - Prebuilt release binary (Go, statically linked, no patchelf)
# Source: https://github.com/betterleaks/betterleaks/releases
# nixpkgs ships v1; v2 adds live validation and `revoke`. In v2, `-v` turns
# on live validation, which sends found credentials to their providers.
#
# To update:
#   1. Run: update-betterleaks (shell alias)
#   2. Or manually:
#      a. Check latest: gh api repos/betterleaks/betterleaks/releases/latest --jq .tag_name
#      b. Get hash: nix-prefetch-url "https://github.com/betterleaks/betterleaks/releases/download/vVERSION/betterleaks_VERSION_linux_x64.tar.gz"
#      c. Convert: nix hash convert --hash-algo sha256 --to sri HASH
#      d. Update version and sha256 below
{ lib, fetchurl, stdenv, ... }:

let
  version = "2.0.3";
  sha256 = "sha256-CDAJBdnFJqGXEneboFCEpzTtn9zGM9pyqOxKcIproqw=";
in
stdenv.mkDerivation {
  pname = "betterleaks";
  inherit version;

  src = fetchurl {
    url = "https://github.com/betterleaks/betterleaks/releases/download/v${version}/betterleaks_${version}_linux_x64.tar.gz";
    inherit sha256;
  };

  sourceRoot = ".";
  dontStrip = true;
  dontPatchELF = true;

  installPhase = ''
    install -Dm755 betterleaks $out/bin/betterleaks
  '';

  meta = {
    description = "Secrets scanner for code, git history and remote sources (${version})";
    homepage = "https://github.com/betterleaks/betterleaks";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "betterleaks";
  };
}
