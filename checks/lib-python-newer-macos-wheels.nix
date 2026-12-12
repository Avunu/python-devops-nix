# lib.python.newerMacosWheels against a stub pyproject-nix package set and a
# stub pypa (docs/library.md, design rule 8), over tests/fixtures/newer-macos-wheels:
# a package whose only macOS wheel needs a newer macOS than the SDK (late-mac),
# one whose macOS wheel the SDK takes (early-mac), and one with no macOS wheel
# (no-mac). The platform is swapped in `pkgs`, so every case evaluates on any
# system.
{ pkgs, self }:
let
  inherit (pkgs) lib;
  checks = self.lib.checks.mk {
    inherit pkgs;
    product = "devops-nix";
  };

  # pyproject-nix's pypa, as far as this overlay uses it: a wheel's file name
  # parsed into its platform tags, and the wheels a platform takes. A macOS tag
  # is taken up to the platform's darwinSdkVersion and only for its
  # architecture; manylinux for Linux on x86_64.
  pypa = {
    parseWheelFileName =
      filename:
      let
        parts = lib.splitString "-" (lib.removeSuffix ".whl" filename);
      in
      {
        inherit filename;
        platformTags = lib.splitString "." (lib.last parts);
      };
    selectWheels =
      platform: _python: files:
      let
        takes =
          tag:
          let
            mac = builtins.match "macosx_([0-9]+)_([0-9]+)_(.+)" tag;
          in
          if mac != null then
            platform.isDarwin
            && lib.elemAt mac 2 == platform.darwinArch
            && lib.versionAtLeast platform.darwinSdkVersion "${lib.elemAt mac 0}.${lib.elemAt mac 1}"
          else
            platform.isLinux && platform.isx86_64 && lib.hasPrefix "manylinux" tag;
      in
      lib.filter (f: lib.any takes f.platformTags) files;
  };

  # nixpkgs with another target platform: all the overlay reads of it.
  on =
    system:
    pkgs
    // {
      stdenv = pkgs.stdenv // {
        targetPlatform =
          lib.systems.elaborate system
          // lib.optionalAttrs (lib.hasSuffix "darwin" system) { darwinSdkVersion = "14.4"; };
      };
    };

  stub =
    name:
    pkgs.stdenvNoCC.mkDerivation {
      inherit name;
      src = pkgs.writeText "${name}-1.0.tar.gz" "";
      dontUnpack = true;
      installPhase = "touch $out";
    };
  wheelHook = pkgs.writeText "pyproject-wheel-hook" "";

  base = lib.makeScope pkgs.newScope (_: {
    early-mac = stub "early-mac";
    late-mac = stub "late-mac";
    no-mac = stub "no-mac";
    pyprojectWheelHook = wheelHook;
  });

  setOn =
    system:
    base.overrideScope (
      self.lib.python.newerMacosWheels {
        pkgs = on system;
        inherit pypa;
        python = null;
        lockFile = ../tests/fixtures/newer-macos-wheels/uv.lock;
      }
    );
  mac = setOn "aarch64-darwin";
  intelMac = setOn "x86_64-darwin";
  linux = setOn "x86_64-linux";

  overridden =
    set:
    lib.filter (n: set.${n}.drvPath != base.${n}.drvPath) [
      "early-mac"
      "late-mac"
      "no-mac"
    ];
  fileOf = drv: baseNameOf (builtins.head drv.src.urls);
in
checks.eval "lib-python-newer-macos-wheels" {
  expected = {
    # Only the package with no wheel the SDK takes, on an Apple-silicon Mac.
    macOverridden = [ "late-mac" ];
    macLateFile = "late_mac-1.0-cp314-cp314-macosx_15_0_arm64.whl";
    # The lock's `sha256:<hex>`, as fetchurl keeps it.
    macLateHash = lib.concatStrings (lib.replicate 64 "4");
    macLateInstalledOnly = true;
    # Its macOS wheel is arm64 only: an Intel Mac keeps the sdist.
    intelMacOverridden = [ ];
    linuxOverridden = [ ];
  };
  actual = {
    macOverridden = overridden mac;
    macLateFile = fileOf mac.late-mac;
    macLateHash = mac.late-mac.src.outputHash;
    macLateInstalledOnly = mac.late-mac.nativeBuildInputs == [ wheelHook ];
    intelMacOverridden = overridden intelMac;
    linuxOverridden = overridden linux;
  };
}
