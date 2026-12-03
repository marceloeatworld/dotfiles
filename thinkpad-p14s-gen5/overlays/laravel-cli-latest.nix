# Laravel CLI - Prebuilt release binary (Rust, musl static, no patchelf)
# Source: https://github.com/laravel/cli-releases/releases
# Replaces laravel.com/install.sh (cargo-dist, installs into ~/.laravel/bin).
# Not nixpkgs `laravel`, which is the older PHP installer. This one also
# scaffolds Laravel for Rust apps: `laravel new example-app --rust`.
#
# To update:
#   1. Run: update-laravel (shell alias)
#   2. Or manually:
#      a. Check latest: gh api repos/laravel/cli-releases/releases/latest --jq .tag_name
#      b. Get hash: nix-prefetch-url "https://github.com/laravel/cli-releases/releases/download/vVERSION/laravel-cli-x86_64-unknown-linux-musl.tar.xz"
#      c. Convert: nix hash convert --hash-algo sha256 --to sri HASH
#      d. Update version and sha256 below

{ lib, fetchurl, stdenv, ... }:

let
  version = "0.3.0";
  sha256 = "sha256-ar8TAiB8Pf7KtvLJ0ivrFCeSws7W2F9pZZtDBaN97TE=";
in
stdenv.mkDerivation {
  pname = "laravel-cli";
  inherit version;

  src = fetchurl {
    url = "https://github.com/laravel/cli-releases/releases/download/v${version}/laravel-cli-x86_64-unknown-linux-musl.tar.xz";
    inherit sha256;
  };

  dontStrip = true;
  dontPatchELF = true;

  installPhase = ''
    install -Dm755 laravel $out/bin/laravel
  '';

  meta = {
    description = "Laravel CLI to create and run Laravel PHP and Rust apps (${version})";
    homepage = "https://github.com/laravel/cli-releases";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "laravel";
  };
}
