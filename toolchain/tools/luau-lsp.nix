{
  stdenv,
  buildFHSEnv,
  fetchurl,
  pkgs,
}:
let
  release_version = "1.71.0";

  binary = stdenv.mkDerivation rec {
    pname = "luau-lsp";
    version = "${release_version}";

    nativeBuildInputs = with pkgs; [
      unzip
    ];

    src = fetchurl {
      url = "https://github.com/JohnnyMorganz/luau-lsp/releases/download/${version}/${pname}-linux-x86_64.zip";
      sha256 = "sha256-jabtICxXe8pZB7pA1D649QyIB/QnqGZiLIgx/cEUGMI=";
    };

    unpackPhase = "unzip $src";

    installPhase = ''
      mkdir -p $out/bin
      cp luau-lsp $out/bin
    '';
  };
in
binary
