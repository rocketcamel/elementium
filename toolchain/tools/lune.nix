{
  stdenv,
  fetchurl,
  buildFHSEnv,
  pkgs,
}:
let
  binary_name = "lune";
  release_version = "0.10.2";
  base_url = "https://github.com/lune-org/lune";
  system = "linux-x86_64";

  binary = stdenv.mkDerivation rec {
    name = "lune";
    version = "v${release_version}";

    nativeBuildInputs = with pkgs; [ unzip ];

    src = fetchurl {
      url = "${base_url}/releases/download/${version}/${binary_name}-${release_version}-${system}.zip";
      sha256 = "sha256-LoO6XBZhAqRpELn3byL1ALr6IRiWCIw44MloIabKm6M=";
    };

    unpackPhase = "unzip $src";

    installPhase = ''
      mkdir -p $out/bin
      cp lune $out/bin
    '';
  };
in
binary
