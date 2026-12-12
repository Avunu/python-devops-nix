# lib.node.pnpmToYarn: the pinned lockgraph builds; python/pnpm_to_yarn.py's
# unit tests run on every interpreter the presets name; the tiny fixture is
# converted with the real lockgraph and node, and its committed yarn.lock is
# that conversion byte for byte; and the command converts and checks the
# fixture. Offline: lockgraph converts the lock it is given, nothing is fetched.
{ pkgs, self }:
let
  inherit (pkgs) lib;
  checks = self.lib.checks.mk {
    inherit pkgs;
    product = "devops-nix";
  };
  lockgraph = import ../lib/node/lockgraph.nix { inherit pkgs; };
  command = self.lib.node.pnpmToYarn { inherit pkgs; };

  # The module and its tests, laid out as the repository has them: the tests
  # find python/ and tests/fixtures/ beside tests/.
  src = pkgs.runCommand "pnpm-to-yarn-src" { } ''
    mkdir -p $out/tests/fixtures
    cp -r ${../python} $out/python
    cp ${../tests/test_pnpm_to_yarn.py} $out/tests/test_pnpm_to_yarn.py
    cp -r ${../tests/fixtures/pnpm-to-yarn} $out/tests/fixtures/pnpm-to-yarn
  '';

  run =
    attr:
    let
      python = pkgs.${attr};
    in
    ''
      echo "== ${attr} (${python.version})"
      ${python.interpreter} -I tests/test_pnpm_to_yarn.py 2>&1
    '';
in
checks.script "lib-pnpm-to-yarn"
  {
    inherit src;
    env = {
      PNPM_TO_YARN_NODE = lib.getExe pkgs.nodejs;
      PNPM_TO_YARN_HELPER = "${../lib/node/lockgraph-convert.mjs}";
      PNPM_TO_YARN_LOCKGRAPH = "${lockgraph}/lib/node_modules/lockgraph/dist/index.js";
      PNPM_TO_YARN_YARN = lib.getExe pkgs.yarn;
    };
  }
  ''
    {
      set -e
      ${lib.concatMapStrings run self.lib.python.defaultInterpreters}
      echo "== the command, on the tiny fixture"
      cp -r tests/fixtures/pnpm-to-yarn/tiny work
      chmod -R u+w work
      rm work/yarn.lock
      ${lib.getExe command} convert work
      diff tests/fixtures/pnpm-to-yarn/tiny/yarn.lock work/yarn.lock
      ${lib.getExe command} check work
      echo "ok"
    } | tee "$out"
  ''
