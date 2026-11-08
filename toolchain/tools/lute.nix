{
  stdenv,
  fetchurl,
  buildFHSEnv,
  pkgs,
}:
let
  binary_name = "lute";
  release_version = "1.0.0";
  base_url = "https://github.com/luau-lang/lute";
  system = "linux-x86_64";

  binary = stdenv.mkDerivation rec {
    name = "lute";
    version = "v${release_version}";

    nativeBuildInputs = with pkgs; [ unzip ];

    src = fetchurl {
      url = "${base_url}/releases/download/${version}/${binary_name}-${system}.zip";
      sha256 = "sha256-3nptqwayHfVyxJJX7CSkzx7NVPuFTehWqjd6EYglXJU=";
    };

    unpackPhase = "unzip $src";

    installPhase = ''
      mkdir -p $out/bin
      cp lute $out/bin
    '';
  };
in
binary
