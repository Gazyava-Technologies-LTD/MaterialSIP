{
  description = "MaterialSIP — Material You (M3 Expressive) SIP softphone powered by PJSIP";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    {
      self,
      nixpkgs,
    }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs supportedSystems (
          system:
          f {
            inherit system;
            pkgs = nixpkgs.legacyPackages.${system};
          }
        );
    in
    {
      overlays.default = final: _prev: {
        materialsip-core = final.callPackage ./nix/materialsip-core.nix { };
        materialsip = final.callPackage ./nix/package.nix {
          inherit (final) materialsip-core;
        };
      };

      packages = forAllSystems (
        { pkgs, ... }:
        let
          materialsip-core = pkgs.callPackage ./nix/materialsip-core.nix { };
          materialsip = pkgs.callPackage ./nix/package.nix {
            inherit materialsip-core;
          };
        in
        {
          inherit materialsip materialsip-core;
          default = materialsip;
        }
      );

      apps = forAllSystems (
        { pkgs, system }:
        {
          default = {
            type = "app";
            program = pkgs.lib.getExe self.packages.${system}.materialsip;
          };
        }
      );

      devShells = forAllSystems (
        { pkgs, ... }:
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              flutter
              cmake
              ninja
              clang
              pkg-config
              git
              gtk3
              glib
              sqlite
              pjsip
              openssl
              alsa-lib
              libpulseaudio
              libopus
              libepoxy
              fontconfig
              dpkg
              zstd
            ];

            shellHook = ''
              export LD_LIBRARY_PATH="${
                pkgs.lib.makeLibraryPath (
                  with pkgs;
                  [
                    sqlite
                    pjsip
                    openssl
                    alsa-lib
                    libpulseaudio
                    libopus
                  ]
                )
              }:''${LD_LIBRARY_PATH:-}"
              echo "MaterialSIP Linux dev shell ready (Flutter + PJSIP + GTK3 + dpkg)."
            '';
          };
        }
      );
    };
}
