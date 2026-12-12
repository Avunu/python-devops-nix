# On a Mac, a locked package whose only macOS wheels need a newer macOS than
# nixpkgs' SDK, installed from one of those wheels rather than from its sdist
# (docs/library.md, Python environment). A pyproject-nix overlay a product
# composes right after uv2nix's, before the package fixes (lib.python.overrides),
# which then apply to the wheel:
#
#   (devops-nix.lib.python.newerMacosWheels {
#     inherit pkgs python;
#     inherit (pyproject-nix.lib) pypa;
#     lockFile = workspaceRoot + "/uv.lock";
#   })
#
# A wheel's `macosx_<major>_<minor>` tag is the oldest macOS it runs on, and
# pyproject-nix takes a macOS wheel only up to nixpkgs' darwinSdkVersion (14.4 in
# nixpkgs 26.11). A package that publishes its macOS wheels for newer releases
# only (plutoprint 0.23 and opencv-python-headless 5.1 ship `macosx_15_0_arm64`
# alone) falls back to its sdist, and those are native builds the sandbox cannot
# do (meson-python, a C++ toolchain, a vendored library): the whole environment
# fails to build on every Mac.
#
# Where the lock has no wheel the SDK accepts but has one for a newer macOS, for
# this architecture and this Python, that wheel is used instead. The choice is
# pyproject-nix's own (`pypa.selectWheels`), made again with no macOS floor, over
# the lock's tags: no package is named. A package with a wheel the SDK takes, one
# with no macOS wheel, and every other platform are left exactly as uv2nix built
# them. A Mac older than such a wheel's tag fails when it imports the package,
# where it failed to build the environment before.
#
# The overlay's attribute names come from the lock alone, never from `prev`,
# which it is part of: deciding them from `prev` would recurse.
{ lib }:
{
  # nixpkgs: stdenv.targetPlatform decides, fetchurl fetches the wheel.
  pkgs,
  # pyproject-nix's lib.pypa (design rule 3: taken from the product).
  pypa,
  # The interpreter the set is built for.
  python,
  # The workspace's uv.lock.
  lockFile,
}:
let
  platform = pkgs.stdenv.targetPlatform;

  # The same platform with any macOS release: only the floor moves, never the
  # architecture or the Python.
  anyMacos = platform // {
    darwinSdkVersion = "999.0";
  };

  lockPackages = (builtins.fromTOML (builtins.readFile lockFile)).package or [ ];

  # The wheel to use instead, or null: only where the SDK takes none and some
  # newer macOS takes one. A wheel the lock names by path, or without a hash,
  # is not fetched here.
  newerWheelOf =
    pkg:
    let
      wheels = map (w: w // { file' = pypa.parseWheelFileName (baseNameOf w.url); }) (
        lib.filter (w: w ? url && w ? hash) (pkg.wheels or [ ])
      );
      files = map (w: w.file') wheels;
      loose = pypa.selectWheels anyMacos python files;
    in
    if wheels == [ ] || pypa.selectWheels platform python files != [ ] || loose == [ ] then
      null
    else
      lib.findFirst (w: w.file'.filename == (builtins.head loose).filename) null wheels;

  chosen = lib.filter (c: c.wheel != null) (
    map (pkg: {
      inherit (pkg) name;
      wheel = newerWheelOf pkg;
    }) lockPackages
  );
in
final: prev:
lib.optionalAttrs platform.isDarwin (
  lib.listToAttrs (
    map (
      c:
      lib.nameValuePair c.name (
        prev.${c.name}.overrideAttrs (_: {
          src = pkgs.fetchurl {
            inherit (c.wheel) url hash;
          };
          # Installed, not built: no build system, as uv2nix gives a package it
          # picked a wheel for.
          nativeBuildInputs = [ final.pyprojectWheelHook ];
        })
      )
    ) chosen
  )
)
