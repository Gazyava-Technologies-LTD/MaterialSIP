{
  lib,
  flutter,
  pkg-config,
  cmake,
  ninja,
  clang,
  gtk3,
  glib,
  sqlite,
  openssl,
  alsa-lib,
  libpulseaudio,
  libopus,
  libepoxy,
  fontconfig,
  pjsip,
  materialsip-core,
}:

let
  runtimeLibs = [
    materialsip-core
    sqlite
    pjsip
    openssl
    alsa-lib
    libpulseaudio
    libopus
  ];
in
flutter.buildFlutterApplication {
  pname = "materialsip";
  version = "1.0.0";

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../pubspec.yaml
      ../pubspec.lock
      ../l10n.yaml
      ../analysis_options.yaml
      ../README.md
      ../assets
      ../lib
      ../linux
      ../packaging/linux
    ];
  };

  # Parse pubspec.lock directly (path literal avoids copying the whole repo on IFD).
  autoPubspecLock = ../pubspec.lock;

  nativeBuildInputs = [
    pkg-config
    cmake
    ninja
    clang
  ];

  buildInputs = [
    gtk3
    glib
    sqlite
    openssl
    alsa-lib
    libpulseaudio
    libopus
    libepoxy
    fontconfig
    pjsip
    materialsip-core
  ];

  cmakeFlags = [
    "-DMATERIALSIP_CORE_LIB=${materialsip-core}/lib/libmaterialsip_core.so"
  ];

  postPatch = ''
    # Prevent sqlite3's Dart native asset hook from trying to download prebuilt
    # binaries inside the offline Nix sandbox; load nixpkgs' libsqlite3.so instead.
    if ! grep -q 'user_defines:' pubspec.yaml; then
      cat >> pubspec.yaml <<'EOF'

hooks:
  user_defines:
    sqlite3:
      source:
        linux: system
        default: sqlite3
EOF
    fi
  '';

  extraWrapProgramArgs = [
    "--prefix"
    "LD_LIBRARY_PATH"
    ":"
    (lib.makeLibraryPath runtimeLibs)
  ];

  postInstall = ''
    if [ -d "$out/app/materialsip/lib" ] && [ ! -f "$out/app/materialsip/lib/libmaterialsip_core.so" ]; then
      install -Dm644 "${materialsip-core}/lib/libmaterialsip_core.so" \
        "$out/app/materialsip/lib/libmaterialsip_core.so"
    fi

    install -Dm644 packaging/linux/io.github.cybertveu.materialsip.desktop \
      "$out/share/applications/io.github.cybertveu.materialsip.desktop"
    install -Dm644 packaging/linux/io.github.cybertveu.materialsip.metainfo.xml \
      "$out/share/metainfo/io.github.cybertveu.materialsip.metainfo.xml"
    install -Dm644 packaging/linux/io.github.cybertveu.materialsip.svg \
      "$out/share/icons/hicolor/scalable/apps/io.github.cybertveu.materialsip.svg"
    install -Dm644 packaging/linux/io.github.cybertveu.materialsip.png \
      "$out/share/icons/hicolor/256x256/apps/io.github.cybertveu.materialsip.png"
  '';

  meta = {
    description = "Modern Material You (M3 Expressive) SIP softphone powered by PJSIP";
    homepage = "https://github.com/Gazyava-Technologies-LTD/MaterialSIP";
    license = lib.licenses.gpl2Plus;
    mainProgram = "materialsip";
    platforms = lib.platforms.linux;
  };
}
