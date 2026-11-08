{
  stdenv,
  buildFHSEnv,
  fetchurl,
  pkgs,
}:
let
  release_version = "0.7.4";
  registry_version = "registry.0.2.3";

  binary = stdenv.mkDerivation rec {
    pname = "pesde";
    version = "v${release_version}+${registry_version}";

    nativeBuildInputs = with pkgs; [
      unzip
    ];

    src = fetchurl {
      url = "https://github.com/pesde-pkg/pesde/releases/download/${version}/pesde-${release_version}-linux-x86_64.zip";
      sha256 = "sha256-Z+zzBSFVZUEtpbT4avDToO9ETPazoVM1PaP9MXKgX8A=";
    };

    unpackPhase = "unzip $src";

    installPhase = ''
      mkdir -p $out/bin
      cp pesde $out/bin
    '';
  };
in
buildFHSEnv {
  name = "pesde";
  targetPkgs = pkgs: [
    binary
    pkgs.zlib
    pkgs.openssl
    pkgs.dbus
  ];
  runScript = "pesde";
}
