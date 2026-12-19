{
  description = "Standalone Flutter and Android Studio development shells on NixOS";

  nixConfig = {
    extra-substituters = [
      "https://nixpkgs-unfree.cachix.org"
      "https://nix-community.cachix.org"
      "https://cache.numtide.com"
    ];
    extra-trusted-public-keys = [
      "nixpkgs-unfree.cachix.org-1:hqvoInulhbV4nJ9yJOEr+4wxhDV4xq2d1DK7S6Nj6rs="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    # Keep llm-agents on its own locked nixpkgs so opencode hits cache.numtide.com
    llm-agents.url = "github:numtide/llm-agents.nix";
  };

  outputs =
    {
      nixpkgs,
      llm-agents,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          android_sdk.accept_license = true;
        };
      };

      buildToolsVersion = "36.0.0";

      androidSdk =
        (pkgs.androidenv.composeAndroidPackages {
          cmdLineToolsVersion = "latest";
          platformVersions = [ "36" ];
          buildToolsVersions = [ buildToolsVersion ];
          abiVersions = [ "arm64-v8a" ];
          includeNDK = false;
          includeEmulator = false;
          includeSystemImages = false;
          extraLicenses = [
            "android-sdk-license"
            "android-sdk-preview-license"
          ];
        }).androidsdk;

      androidHome = "${androidSdk}/libexec/android-sdk";
      aapt2Path = "${androidHome}/build-tools/${buildToolsVersion}/aapt2";
      gradlePkg = pkgs.gradle.override { jdk = pkgs.jdk21; };
      studio = pkgs.androidStudioPackages.stable.withSdk androidSdk;
      opencode = llm-agents.packages.${system}.opencode;

      commonAndroidEnv = {
        ANDROID_HOME = androidHome;
        ANDROID_SDK_ROOT = androidHome;
        JAVA_HOME = pkgs.jdk21.home;
        # Force AGP to use Nix-patched aapt2 and pinned JDK
        GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${aapt2Path} -Dorg.gradle.java.home=${pkgs.jdk21.home}";
        ORG_GRADLE_PROJECT_android_aapt2FromMavenOverride = aapt2Path;
      };

      commonAndroidPkgs = [
        androidSdk
        gradlePkg
        pkgs.jdk21
        pkgs.cmake
        pkgs.ninja
        pkgs.android-tools
      ];

      commonCacheHook = ''
        export ANDROID_USER_HOME="''${ANDROID_USER_HOME:-$HOME/.android}"
        export GRADLE_USER_HOME="''${GRADLE_USER_HOME:-''${XDG_CACHE_HOME:-$HOME/.cache}/gradle}"
      '';

      # Combined gdk-pixbuf loaders.cache (includes librsvg for Adwaita SVG icons)
      gdkPixbufCache =
        pkgs.runCommand "gdk-pixbuf-loaders-cache"
          {
            nativeBuildInputs = [ pkgs.gdk-pixbuf ];
          }
          ''
            gdk-pixbuf-query-loaders \
              ${pkgs.gdk-pixbuf}/lib/gdk-pixbuf-2.0/2.10.0/loaders/*.so \
              ${pkgs.librsvg}/lib/gdk-pixbuf-2.0/2.10.0/loaders/*.so \
              > $out
          '';

      flutterDesktopLibs = with pkgs; [
        stdenv.cc.cc.lib
        gtk3
        glib
        libepoxy
        libGL
        libglvnd
        vulkan-loader
        wayland
        libxkbcommon
        libx11
        libxcursor
        libxi
        libxrandr
        at-spi2-core
        dbus
      ];
    in
    {
      devShells.${system} = {
        flutter = pkgs.mkShell (
          commonAndroidEnv
          // {
            nativeBuildInputs = [
              pkgs.clang
              pkgs.cmake
              pkgs.ninja
              pkgs.pkg-config
              opencode
            ];

            buildInputs =
              commonAndroidPkgs
              ++ flutterDesktopLibs
              ++ (with pkgs; [
                flutter
                pcre2
                libsysprof-capture
                adwaita-icon-theme
                hicolor-icon-theme
                gsettings-desktop-schemas
                pango
                harfbuzz
                atk
                gdk-pixbuf
                librsvg
                fontconfig
                freetype
                libdrm
              ]);

            FLUTTER_SUPPRESS_ANALYTICS = "true";
            DART_SUPPRESS_ANALYTICS = "true";

            shellHook = ''
              export CC="clang"
              export CXX="clang++"
              export PUB_CACHE="''${PUB_CACHE:-''${XDG_CACHE_HOME:-$HOME/.cache}/pub-cache}"
              ${commonCacheHook}

              # Auto-detect host Chromium-based browser (Helium / Chrome / Chromium) for Web target.
              # If using an AppImage wrapper that drops flags, run `flutter run -d web-server` instead.
              if [ -z "''${CHROME_EXECUTABLE:-}" ]; then
                for bin in helium helium-browser google-chrome-stable chromium; do
                  if found="$(command -v "$bin" 2>/dev/null)"; then
                    export CHROME_EXECUTABLE="$found"
                    break
                  fi
                done
              fi

              export GSETTINGS_SCHEMA_DIR="${pkgs.gtk3}/share/glib-2.0/schemas"
              export GDK_PIXBUF_MODULE_FILE="${gdkPixbufCache}"
              export XCURSOR_THEME="''${XCURSOR_THEME:-Adwaita}"
              export XCURSOR_PATH="${pkgs.adwaita-icon-theme}/share/icons:''${XCURSOR_PATH:-}"
              export XDG_DATA_DIRS="${pkgs.adwaita-icon-theme}/share:${pkgs.hicolor-icon-theme}/share:${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}:${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
              export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath flutterDesktopLibs}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
            '';
          }
        );

        android-studio = pkgs.mkShell (
          commonAndroidEnv
          // {
            packages = [
              studio
              opencode
            ]
            ++ commonAndroidPkgs;

            # Fix blank JetBrains/Java windows on tiling Wayland compositors
            _JAVA_AWT_WM_NONREPARENTING = "1";

            shellHook = ''
              ${commonCacheHook}
              mkdir -p "$HOME/.config/android-studio"

              # Skip Studio's first-run SDK download wizard
              if [ ! -f "$HOME/.config/android-studio/idea.properties" ]; then
                echo "disable.android.first.run=true" > "$HOME/.config/android-studio/idea.properties"
              fi
              export STUDIO_PROPERTIES="$HOME/.config/android-studio/idea.properties"
            '';
          }
        );
      };
    };
}
