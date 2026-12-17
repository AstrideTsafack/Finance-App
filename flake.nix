{
  description = "HCI finance app";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/25.11";
    flake-utils.url = "github:numtide/flake-utils";
  };
  outputs =
    {
      nixpkgs,
      flake-utils,
      ...
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config = {
            android_sdk.accept_license = true;
            allowUnfree = true;
          };
        };
        buildToolsVersion = "35.0.0";
        androidComposition = pkgs.androidenv.composeAndroidPackages {
          includeNDK = true;
          ndkVersion = "28.2.13676358";
          includeCmake = true;
          cmakeVersions = [ "3.22.1" ];
          buildToolsVersions = [
            buildToolsVersion
            "28.0.3"
          ];
          platformVersions = [
            "36"
          ];
          abiVersions = [
            "arm64-v8a"
          ];
        };
        androidSdk = androidComposition.androidsdk;
      in
      {
        devShells.default = pkgs.mkShell {
          ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
          GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${androidSdk}/libexec/android-sdk/build-tools/${buildToolsVersion}/aapt2";
          buildInputs = with pkgs; [
            flutter
            androidSdk
            jdk
          ];
        };
        devShells.withoutAndroidSdk = pkgs.mkShell {
          buildInputs = with pkgs; [
            flutter
          ];
        };
      }
    );
}
