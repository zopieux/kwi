{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (_system: pkgs:
        let
          libghostty-vt = pkgs.stdenv.mkDerivation {
            pname = "libghostty-vt";
            version = "1.0.2";
            src = pkgs.fetchurl {
              url = "https://release.files.ghostty.org/libghostty-vt/1.0.2/libghostty-vt-1.0.2.tar.gz";
              sha256 = "1dcafa8a3357f3a6bbf4f2696e61de611400c5469518716793dfffd35f008b3e";
            };
            deps = pkgs.fetchurl {
              url = "https://release.files.ghostty.org/libghostty-vt/1.0.2/libghostty-vt-1.0.2-deps.tar.gz";
              sha256 = "c56156dbea82fdf71f13bf0d704cdf4393b6a04208d7f9691e0d7f60c7f9ca4d";
            };
            nativeBuildInputs = [ pkgs.zig_0_17 ];
            dontConfigure = true;
            buildPhase = ''
              mkdir -p zig-packages zig-cache
              tar -xzf "$deps" --strip-components=1 -C zig-packages
              ZIG_GLOBAL_CACHE_DIR="$PWD/zig-cache" zig build \
                --system "$PWD/zig-packages" \
                -Doptimize=ReleaseFast \
                -Dcpu=baseline \
                --prefix "$out"
            '';
            dontInstall = true;
          };
        in
        {
          default = pkgs.clangStdenv.mkDerivation {
            pname = "kwi";
            version = "0.1.80";
            src = ./.;
            meta.mainProgram = "kwi";

            nativeBuildInputs = with pkgs; [
              cmake
              ninja
              pkg-config
              gettext
              python3
              qt6.wrapQtAppsHook
              kdePackages.extra-cmake-modules
            ];

            buildInputs = [
              libghostty-vt
              pkgs.llvmPackages.openmp
            ] ++ (with pkgs.qt6; [
              qtbase
              qtdeclarative
              qtshadertools
              qtsvg
              qttools
            ]) ++ (with pkgs.kdePackages; [
              kcoreaddons
              kconfig
              kguiaddons
              ki18n
              kirigami
              kpty
              kio
              knotifications
              kwindowsystem
              kcolorscheme
              kirigami-addons
              kdbusaddons
              kirigami-app-components
              kparts
              kxmlgui
              kwidgetsaddons
              kiconthemes
              qqc2-desktop-style
              kitemmodels
            ]);
          };
        });

      devShells = forAllSystems (system: pkgs: {
        default = pkgs.mkShell.override { stdenv = pkgs.clangStdenv; } {
          inputsFrom = [ self.packages.${system}.default ];
          packages = with pkgs; [
            clang-tools
            lldb
          ];
          CMAKE_EXPORT_COMPILE_COMMANDS = "1";
        };
      });
    };
}
