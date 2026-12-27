{
  lib,
  stdenv,
  cmake,
  ninja,
  pkg-config,
  pjsip,
  openssl,
  alsa-lib,
  libopus,
}:

stdenv.mkDerivation {
  pname = "materialsip-core";
  version = "1.0.0";

  src = lib.fileset.toSource {
    root = ../native/materialsip_core;
    fileset = ../native/materialsip_core;
  };

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
  ];

  buildInputs = [
    pjsip
    openssl
    alsa-lib
    libopus
  ];

  cmakeFlags = [
    "-DCMAKE_BUILD_TYPE=Release"
  ];

  meta = {
    description = "Native PJSIP (pjsua2) C-ABI shared library for MaterialSIP";
    homepage = "https://github.com/Gazyava-Technologies-LTD/MaterialSIP";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
  };
}
