{
  description = "Standalone Android Studio development environment on NixOS";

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
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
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
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = [
          studio
          androidSdk
          gradlePkg
          pkgs.jdk21
          pkgs.cmake
          pkgs.ninja
          pkgs.android-tools
          llm-agents.packages.${system}.opencode
        ];

        ANDROID_HOME = androidHome;
        ANDROID_SDK_ROOT = androidHome;
        JAVA_HOME = pkgs.jdk21.home;

        # Force AGP to use Nix-patched aapt2 and pinned JDK
        GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${aapt2Path} -Dorg.gradle.java.home=${pkgs.jdk21.home}";
        ORG_GRADLE_PROJECT_android_aapt2FromMavenOverride = aapt2Path;

        # Fix blank JetBrains/Java windows on tiling Wayland compositors
        _JAVA_AWT_WM_NONREPARENTING = "1";

        shellHook = ''
          export ANDROID_USER_HOME="''${ANDROID_USER_HOME:-$HOME/.android}"
          export GRADLE_USER_HOME="''${GRADLE_USER_HOME:-$HOME/.cache/gradle}"
          mkdir -p "$HOME/.config/android-studio"

          # Skip Studio's first-run SDK download wizard
          if [ ! -f "$HOME/.config/android-studio/idea.properties" ]; then
            echo "disable.android.first.run=true" > "$HOME/.config/android-studio/idea.properties"
          fi
          export STUDIO_PROPERTIES="$HOME/.config/android-studio/idea.properties"
        '';
      };
    };
}
