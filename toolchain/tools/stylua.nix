{
  stdenv,
  fetchurl,
  buildFHSEnv,
  pkgs,
}:
let
  binary_name = "stylua";
  release_version = "2.5.2";

  binary = stdenv.mkDerivation rec {
    name = "stylua";
    version = "v${release_version}";

    nativeBuildInputs = with pkgs; [ unzip ];

    src = fetchurl {
      url = "https://github.com/JohnnyMorganz/StyLua/releases/download/${version}/${binary_name}-linux-x86_64.zip";
      sha256 = "sha256-vLDYVekfEC8oo3DoUPhWaztEt55idNgG6lJGg3wP1as=";
    };

    unpackPhase = "unzip $src";

    installPhase = ''
      mkdir -p $out/bin
      cp stylua $out/bin
    '';
  };
in
binary
