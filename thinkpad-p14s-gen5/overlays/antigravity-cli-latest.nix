# Antigravity CLI Latest - Google's terminal agent (agy), successor of Gemini CLI
# Source: https://storage.googleapis.com/antigravity-public/antigravity-cli
# Asset: linux-x64 tarball (one glibc binary, patched by autoPatchelfHook).
# Upstream no longer lists the static linux-x64-musl asset in any manifest
# (seen 2026-12-25, old versions included).
#
# nixpkgs lags behind upstream. Download URLs carry a build id next to the
# version, and the release manifest publishes a sha512 for every asset, so the
# hash below is upstream's own (no prefetch needed).
#
# To update:
#   1. Run: update-antigravity-cli (shell alias)
#   2. Or manually:
#      a. Check latest: curl -sL https://storage.googleapis.com/antigravity-public/antigravity-cli/latest
#      b. Read the asset: curl -sL https://storage.googleapis.com/antigravity-public/antigravity-cli/VERSION/manifest.json | jq '.platforms."linux-x64"'
#         (the build id is the number after "VERSION-" in the url)
#      c. Convert: nix hash convert --hash-algo sha512 --to sri SHA512
#      d. Update version, buildId and hash below
{ lib, fetchurl, stdenv, autoPatchelfHook, ... }:

let
  version = "1.6.5";
  buildId = "6315821237141504";
  hash = "sha512-ZapvCHNbkRoAZLMvKDR/MtrghKOOUB8q12ZNLNEceOamnOF70X8o7Iz927mTtqKuYsZGE4FsRl7ApUV2KGWg7A==";
in
stdenv.mkDerivation {
  pname = "antigravity-cli";
  inherit version;

  src = fetchurl {
    url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/${version}-${buildId}/linux-x64/cli_linux_x64.tar.gz";
    inherit hash;
  };

  sourceRoot = ".";

  nativeBuildInputs = [ autoPatchelfHook ];

  dontStrip = true;

  installPhase = ''
    install -Dm755 antigravity $out/bin/agy
  '';

  meta = {
    description = "Antigravity CLI - Google's terminal AI agent (${version})";
    homepage = "https://antigravity.google";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "agy";
  };
}
