---
title: Conventions
description: How frappe-nix and odoo-nix name and do the jobs they both do, where each product stands on each decision, and the repository conventions wordpress-nix also follows.
order: 1
tags: [conventions, frappe-nix, odoo-nix, wordpress-nix]
updated: 2026-12-09
---

# Conventions

How frappe-nix and odoo-nix name and do the jobs they both do. Where the two products do the same job, they do it the same way and under the same names. This page records one decision per job and where each product stands on it.

wordpress-nix, which packages WordPress (PHP, Composer) rather than a Python framework, follows only the repository and standards conventions here: [CI](#ci) (Dependabot auto-merge, with `flake` and `smoke` as its gate), [Relock push](#relock-push) and [Deployment projects](#deployment-projects). The rest name the Python products' jobs.

It is the record of what the products do on their `main` branches as of 2026-10-28. odoo-nix v2.0.0 shipped most of it, and the rest (odoo-nix#114, #115, #118 and #122) ships in its next release. frappe-nix's `main` has all of it, with its 2.0.0 changes (frappe-nix#212). Those ship as frappe-nix 2.0.0, through a `Release-As: 2.0.0` footer: its release pull request, frappe-nix#215 (_pending_), is 2.0.0 and lists each change. It was first drafted on 2026-10-16, and what is left is tracked in each repository's issues. A pull request that changes a convention, or a product's adoption of one, updates this page.

## How to read this

Each section gives:

-   **Convention**: what both products do.
-   **Adopted**: where each product stands, with the pull request that adopted it where that helps. `frappe-nix#N` and `odoo-nix#N` are the products' pull requests; `#N` is this repository's. A linked number is an open issue. A pull request still open on 2026-10-28 is marked _pending_.
-   **Status**: _decided_ (both products follow it, or are bound to), or _partial_ (one product, or part of the convention, is not there yet; the Adopted line says what).
-   **Check**: what checks the convention mechanically. A check this repository ships is named; a product registers the conformance checks through [`lib.checks.conventions`](#tests). Where the base does not ship one, the line says so and names the product's own tests where they cover it.

`<P>` stands for the product's environment prefix (`FRAPPE`, `ODOO`), and `<p>` for its lower-case name (`frappe`, `odoo`).

### Renames and the 1.x line

Both products moved to the names here, even where that was a breaking change. Every rename ships with a migration note in the product's changelog and upgrading page. Every renamed option, flag and environment variable keeps an alias that warns until the product's next major release, a deliberate `Release-As: 2.0.0`, so a consumer on a 1.x release never loses a name it set. Through 1.x, in flake-parts `perSystem` and in odoo-nix's devenv module, the alias went on the product's internal `deprecations` list, folded into `lib.warn`, because `mkRenamedOptionModule` cannot warn there (odoo-nix's devenv module renamed with `lib.doRename` and `warn = false` beside that list); the NixOS modules used `mkRenamedOptionModule`. Since 2.0.0, the NixOS modules refuse a removed option with `mkRemovedOptionModule`, and the devenv modules with a `removed` helper of their own.

A change that alters a running deployment without anyone asking for it ships opt-in through 1.x and becomes the default in 2.0.0: unit hardening, non-root containers and odoo-nix's role image name. Both products made those the defaults in their 2.0.0 (odoo-nix#99, frappe-nix#212). Their 2.0.0 also removed every alias. An old option or flag is refused, with a message naming its replacement, and an old environment variable is no longer read. odoo-nix's 2.0.0 changes are odoo-nix#97 and #98, merged through odoo-nix#99, which this page cites.

## Naming rule

Option names follow one rule.

1.  **Structure follows nixpkgs.** Use `enable`, `package`, `user` and `group`, `dataDir` or `stateDir`, `environmentFiles` and `openFirewall`. Use `settings` for a freeform attribute set rendered into the framework's config file (RFC 42). Key multi-tenant modules by hostname, as in `services.wordpress.sites.<host>` and `services.nginx.virtualHosts.<host>`.
2.  **Names for things frappe-nix or odoo-nix invented are shared.** That covers the project identity, ports, guards, the mail catcher and the restore flags. Both products use the same word.
3.  **Names that mirror a framework config key use that framework's word**, in camelCase. Frappe's `default_site` is `defaultSite`; Odoo's `db_name` is `dbName`. Two frameworks with different concepts keep different names.

nixpkgs is not consistent about the option for an app's public hostname (nextcloud `hostName`, discourse `hostname`, odoo `domain`, mastodon `localDomain`, mediawiki `url`). Part 3 settles it: each product keeps the shape its nixpkgs neighbour uses, if there is one.

## Environment variables

### Tool-owned variables

-   **Convention:** every environment variable a product's own tools read or export is `<P>_NIX_*`: `FRAPPE_NIX_*` and `ODOO_NIX_*`. Both export `<P>_NIX_DEVGUARD`. devguard's settings are `<P>_DEVGUARD_*` (see [The core and the product's package](#the-core-and-the-products-package)).
-   **Adopted:**
    -   frappe-nix (frappe-nix#123) exports `FRAPPE_NIX_DEVGUARD` and reads `FRAPPE_NIX_RESTORE_ALLOW_UNGUARDED`, `FRAPPE_NIX_BACKUP_SOURCE`, `FRAPPE_NIX_RCLONE` (`FRAPPE_NIX_MC` until minio-client went) and `FRAPPE_NIX_BACKUP_CACHE`. The old names (`FRAPPE_RESTORE_ALLOW_UNGUARDED`, `FRAPPE_BACKUP_SOURCE`, `FRAPPE_BACKUP_MC`, `FRAPPE_BACKUP_CACHE`, `FRAPPE_OFFLINE_MIGRATE*`, `FRAPPE_BENCH_UPDATE_FORCE` and others) were read with a warning through 1.x, and 2.0.0 no longer reads them (frappe-nix#212). `FRAPPE_UNIXSOCK_ENABLED` is still outside the pattern, and frappe-runtime reads its own `FRAPPE_SERVE_ASSETS` and `FRAPPE_WEB_THREADS`.
    -   odoo-nix (odoo-nix#57) reads `ODOO_NIX_*` and exports `ODOO_NIX_DEVGUARD`. Its 2.0.0 no longer reads `ODOO_DB`, `ODOO_TEST_ALLOW_SKIP`, `ODOO_GEVENT_PORT` or `ODOO_NIX_JOURNALD`. The container's health probe reads only `ODOO_NIX_HTTP_PORT`, and a test's `ODOO_PRESETS` is `ODOO_NIX_PRESETS` (odoo-nix#122). The only names outside the pattern are Odoo's own, `ODOO_RC` and `ODOO_HTTP_SOCKET_FD`.
-   **Status:** partial: frappe-nix's own names outside the pattern, `FRAPPE_UNIXSOCK_ENABLED` among them. odoo-nix follows it, and runs `env-vars` (odoo-nix#122). frappe-nix runs it too (frappe-nix#213), with those names as exceptions until each is sorted.
-   **Check:** `env-vars` (`lib.checks.envVars`, through [`lib.checks.conventions`](#tests)): every name in the product's namespace (`<P>_*`) that its Python, shell and Nix read or set is `<P>_NIX_*` or `<P>_DEVGUARD_*`, and `<P>_NIX_DEVGUARD` is among them. It finds a name where the source uses it as a variable: expanded (`$NAME`, `${NAME:-…}`), as a whole string literal (`os.environ.get("NAME")`, or a helper of the product's own), set (`NAME=`, `export`, `unset`, makeWrapper's `--set`), or as a Nix attribute (`env.NAME = …`). A name on a comment line, inside a longer string or as a Python constant does not count. `$NAME` counts anywhere, a docstring's too. No scan can tell what a name is for, so two kinds of name count that are not the environment's. One is a quoted template key (frappe-init's `"FRAPPE_VERSION": st.version`). The other is a shell script's own variable (`FRAPPE_SHA="$(git rev-parse HEAD)"` in a test). A script writes its own variables in lower case. A product lists the framework's own variables, an old name its tests set to show it is no longer read, and names that are not variables, such as a template's keys, in `envVars.exceptions`. It lists the directories not to scan, such as fixtures, in `envVars.ignore`:

    ```nix
    envVars.exceptions = [
      "FRAPPE_BACKUP_SOURCE" # FRAPPE_NIX_BACKUP_SOURCE's 1.x name, which a test shows is not read
      "FRAPPE_SERVE_ASSETS" # frappe-runtime's own
      "FRAPPE_VERSION" # frappe-init's template key
    ];
    ```

    An exception that is not found, or that follows the rule, fails the check. The list is often in the scanned tree, but it is not a use of its names. The check skips a Nix list of just those strings, in that order, as above. It scans a list built another way (`a ++ b`), so a stale name there counts as found. The check does not see a name built at run time (`f"{prefix}_NIX_…"`), nor a tool-owned name outside `<P>_*`.

    odoo-nix runs it (odoo-nix#122), with `ODOO_RC` and `ODOO_HTTP_SOCKET_FD` as its exceptions. frappe-nix runs it too (frappe-nix#213). Its exceptions are Frappe's own variables (`FRAPPE_BENCH_ROOT`, `FRAPPE_SITE`, `FRAPPE_DB_SOCKET` and others), frappe-runtime's, frappe-init's template keys (`FRAPPE_VERSION`, `FRAPPE_BRANCH`), the 1.x names its tests set to show 2.0.0 ignores them, and frappe-nix's own names still to sort. It writes the test scripts' own variables in lower case (`FRAPPE_INIT`, `FRAPPE_SHA`, `FRAPPE_REV` were upper case).

The backup fetch layer (`lib.backups`) reads `<P>_NIX_BACKUP_SOURCE`, `<P>_NIX_RCLONE` and `<P>_NIX_BACKUP_CACHE`. Its `legacyEnv` argument reads an old name, with a warning, for the deprecation window. The connection itself keeps the names the `backup-access` secret already uses in both products, which belong to the secret's format rather than to a product: `BACKUPS_URL`, `BACKUPS_ACCESS_KEY`, `BACKUPS_SECRET_KEY`, `BACKUPS_BUCKET`, `BACKUPS_PREFIX`, and the optional `BACKUPS_REGION`, which the layer otherwise reads from `BACKUPS_URL`'s host name.

The client was minio-client until nixpkgs marked it insecure, as abandoned upstream; it is rclone now. `<P>_NIX_MC`, its `legacyEnv` name, and an mc target (`<alias>/<bucket>/…`) as `<P>_NIX_BACKUP_SOURCE` are refused with what replaced them: `<P>_NIX_RCLONE`, and an rclone target (`<remote>:<bucket>/…`).

## Secrets

-   **Convention:** both products declare their secrets with `lib.secrets.mkModule` at `<p>-nix.secrets`, with one option tree: `enable`, `dir`, `relDir`, `recipients`, `hostRecipients`, `identityPaths`, `backupAccess.{enable,hosts}`, `extra.<name>.{format,var,hosts}`, plus frappe-nix's `sites` as a group. Shell variables are `<p>_<role>` (`odoo_backup_access`), and `<p>_<role>_<unit>` for a group's units (`frappe_db_password_erp_example_com`). The flake output is `flake.lib.secrets` in both. The dev-shell commands are `edit-secret`, `rekey-secrets`, `check-secrets` and `setup-backup-access`, from `lib.secrets.tools`. `edit-secret`, `rekey-secrets` and `setup-backup-access` are Python with rich prompts (#15), and `check-secrets` is an `exec` shim over agecheck.
-   **Adopted:** frappe-nix#97 and odoo-nix#52. `flake.lib.frappeSecrets` and `flake.lib.odooSecrets` were aliases (`libAliases`) through 1.x, and each product's 2.0.0 removed them (odoo-nix#99, frappe-nix#212). `backupAccess.hosts` defaults to false in frappe-nix and true in odoo-nix, whose server reads the same secret; that stays a product's choice of its role's default.
-   **Status:** decided.
-   **Check:** the base's `lib-secrets-module`, `lib-secrets-schema`, `lib-secrets-cli`, `lib-secret-tools` and `lib-agecheck`. Adoption was shown by comparing each product's rules file and agenix-shell secret set before and after, as JSON.

## Restore

`bench restore` (frappe-nix) and `odoo db restore` (odoo-nix) take the same flags and options.

### Overwrite

-   **Convention:** restore overwrites an existing database by default. `--no-force` refuses instead.
-   **Adopted:** frappe-nix always did (frappe-nix#98 kept it). odoo-nix since odoo-nix#53. Its old opt-in, `--force`, was a no-op with a warning through 1.x, and is a usage error since its 2.0.0 (odoo-nix#99).
-   **Status:** decided.
-   **Check:** `command-flags` (`lib.checks.commandFlags`, through [`lib.checks.conventions`](#tests)) for `--no-force` in restore's `--help`. Each product's restore tests assert the behaviour (frappe-nix's `tests/bench-restore.sh`).

### Migrate after restore

-   **Convention:** restore runs the framework's migration afterwards, on by default. `--no-migrate` and `restore.migrate` turn it off.
-   **Adopted:** frappe-nix always had both. odoo-nix since odoo-nix#53 (`--migrate/--no-migrate`, `restore.migrate`).
-   **Status:** decided.
-   **Check:** `option-paths` (`lib.checks.optionPaths`, through [`lib.checks.conventions`](#tests)) for `restore.migrate`, and `command-flags` (`lib.checks.commandFlags`) for `--no-migrate`.

### Neutralise

-   **Convention:** `--neutralize`, `--no-neutralize` and `restore.neutralize` in both. In frappe-nix, neutralising pauses the scheduler and mutes mail in the restored database, as defence in depth below devguard.
-   **Adopted:** odoo-nix had both; its `restore.neutralize` is on in the development shell and off on a server. frappe-nix since frappe-nix#98 and #123, with `restore.neutralize` on by default; a restore from an explicit file is neutralised only with `--neutralize`.
-   **Status:** decided.
-   **Check:** `option-paths` (`lib.checks.optionPaths`, through [`lib.checks.conventions`](#tests)) for `restore.neutralize`, and `command-flags` (`lib.checks.commandFlags`) for `--neutralize` and `--no-neutralize`.

### Files

-   **Convention:** `--files` and `restore.files`. frappe-nix keeps `--private-files` as its own extra.
-   **Adopted:** frappe-nix#123: `restore.files` is a bool or `"none" | "private" | "all"` (default `"none"`), since Frappe has private and public files; `restore.withFiles`, its 1.x alias, is refused since 2.0.0 (frappe-nix#212). odoo-nix#57: `--files/--no-files` and `restore.files`; `--attachments` and `restore.attachments`, its 1.x aliases, are refused since its 2.0.0 (odoo-nix#99).
-   **Status:** decided.
-   **Check:** `option-paths` (`lib.checks.optionPaths`, through [`lib.checks.conventions`](#tests)) for `restore.files`, and `command-flags` (`lib.checks.commandFlags`) for `--files`.

### Unguarded restore

-   **Convention:** restore refuses to run without devguard, unless `<P>_NIX_RESTORE_ALLOW_UNGUARDED` is set. `restore.requireDevguard` (default true) in both.
-   **Adopted:** frappe-nix#98 and #123; odoo-nix#53, whose command line also reads `ODOO_NIX_RESTORE_REQUIRE_DEVGUARD`.
-   **Status:** decided.
-   **Check:** `option-paths` (`lib.checks.optionPaths`, through [`lib.checks.conventions`](#tests)) for `restore.requireDevguard`, and `env-vars` (`lib.checks.envVars`) that the product's source uses `<P>_NIX_RESTORE_ALLOW_UNGUARDED`. The refusal is in each product's restore tests.

### Point in time (`--at`)

-   **Convention:** `--at` accepts ISO 8601 in both, and each product's own backup naming as well. A backup's exact name wins; otherwise the value's digits are matched as a prefix of the backup's `YYYYMMDDHHMMSS`, so any leading part of a date or time picks the newest backup within it (`2026-10` is the newest of October 2026). A trailing `Z` is accepted; other offsets, fractions and words are refused. Times are the backup's own clock. Implemented once, in `lib.backups` (`parse_at`, `pick`).
-   **Adopted:** both, through the base's fetch layer (frappe-nix#98, odoo-nix#53).
-   **Status:** decided.
-   **Check:** the base's `lib-backups` tests the parser on every preset interpreter, and drives the command with each form. `command-flags` (`lib.checks.commandFlags`, through [`lib.checks.conventions`](#tests)) checks that restore's `--help` lists `--at`.

## devguard

### SMTP port

-   **Convention:** the option is named `port`, matching both Python settings schemas. Where it lives is in [the development shell option tree](#the-development-shell-option-tree): `mailpit.port`.
-   **Adopted:** frappe-nix#124 and odoo-nix#58. frappe-nix's `devguard.mail.smtpPort` and `devguard.mail.port`, and odoo-nix's `devguard.mail.port`, were aliases through 1.x, and are refused since each product's 2.0.0 (odoo-nix#99, frappe-nix#212).
-   **Status:** decided.
-   **Check:** `option-paths` (`lib.checks.optionPaths`, through [`lib.checks.conventions`](#tests)) for `mailpit.port`.

### Job denylist

-   **Convention:** `devguard.jobs.{enable,extraBlocked}`, and `blocked_jobs` in the Python settings. Log lines keep the framework's words (scheduler, crons). frappe-nix's `blockServerScripts` is `devguard.jobs.blockServerScripts`. In the Python settings, `guards.jobs.blocked_jobs` is the product's built-in list (its default), `guards.jobs.extra_blocked` the consumer's additions (`extraBlocked`, baked), and the guard reads their union, in order, as `settings().blocked_jobs`, which the core provides.
-   **Adopted:** frappe-nix#112 and #124; odoo-nix#56 and #58. `scheduler` (frappe-nix) and `crons` (odoo-nix) were aliases through 1.x, and are refused since each product's 2.0.0 (odoo-nix#99, frappe-nix#212).
-   **Status:** decided.
-   **Check:** `option-paths` (`lib.checks.optionPaths`, through [`lib.checks.conventions`](#tests)) for `devguard.jobs.enable` and `devguard.jobs.extraBlocked`. `lib-devguard` tests the union.

### Shared guard names

-   **Convention:** the guards both products have keep their names, `egress`, `mail`, `mail_stdlib`, `objectstore`, `backups`, `jobs` and `webhooks`, with the same option shape under each (`enable` and the same settings). Product guards sit beside them (frappe-nix's `integrations`, `google` and `plaid`; odoo-nix's `iap`).
-   **Adopted:** both (frappe-nix#124, odoo-nix#58).
-   **Status:** decided.
-   **Check:** `option-paths` (`lib.checks.optionPaths`, through [`lib.checks.conventions`](#tests)): `devguard.<guard>.enable` for each shared guard with an option of its own (`mail_stdlib` has none), and the settings [the development shell option tree](#the-development-shell-option-tree) names. It does not compare a guard's other settings between the products.

### The core and the product's package

-   **Convention:** each product's guard package is `<p>_devguard`, built by `lib.devguard.mkPackage { pkgs, name, src, settings }` from this repository's core (`python/devguard`: `__init__.py`, `_hook.py`, `_settings.py`, `_patch.py`, `guards/egress.py`, `guards/mail_stdlib.py`) and the product's own tree, and grafted into the development virtualenv only, with `lib.python.withGrafts`. The build fails on a file both trees have, so a product cannot shadow the core. The product's tree holds:

    -   `_product.py`, the contract:

        | Name | Required | What |
        | --- | --- | --- |
        | `ENV_PREFIX` | yes | `<P>`. The settings variables are `<P>_DEVGUARD_*`. |
        | `FRAMEWORK`, `PRODUCT` | yes | What a fail-closed `require` names: "`<FRAMEWORK>`'s internals have moved … Update `<PRODUCT>`". |
        | `DEFAULTS` | no | `{ "guards": { <guard>: { <key>: value } } }`, merged over the core's defaults key by key: the product's own guards' settings, and any core default it changes. |
        | `GUARDS` | no | The product's guard modules, by name under `guards/`, installed after `egress` and `mail_stdlib`, in order. |
        | `EGRESS_ALLOW` | no | `((<guard>, <key>), …)`: settings lists egress allows as well as `egress.allow_hosts` (frappe-nix's `("integrations", "allow_hosts")`). |
        | `log(guard, message)` | no | An extra log sink beside stderr (frappe-nix's `frappe.logger`). Its exceptions are swallowed. |
        | `user_error(guard, message)` | no | Raises the framework's user-facing error (`frappe.throw`, Odoo's `UserError`), for `_patch.user_error`. Without it, or if it returns, `DevGuardBlocked` is raised. |

    -   `guards/<guard>.py` for each guard of its own, each with `NAME` and `install()`, built on the core's `_hook.on_import` and `_patch` helpers;
    -   its own helpers, in a module of its own (`_frappe.py`, `_odoo.py`), not in `_patch.py`.

    The package name is not in the contract: the core reads it from the package itself, so the log prefix cannot disagree with the directory.

    Settings resolve, highest first: the environment (`<P>_DEVGUARD_<GUARD>_<KEY>`, plus `<P>_DEVGUARD_ENABLED` and `<P>_DEVGUARD_DISABLE=<guard>,…`); the runtime file (`$<P>_DEVGUARD_RUNTIME`, else `$DEVENV_RUNTIME/devguard-runtime.json`), which the shell writes with the values only known once its processes start; the baked `_baked.json` (`mkPackage`'s `settings`); the product's defaults; the core's. The schema is `{ "enabled", "guards": { <guard>: { "enable", … } } }`, in snake_case. The core reads `egress.allow_hosts`, `mail.{host,port,http_port,pop3_enabled,pop3_port,pop3_user,pop3_password}` and `jobs.{blocked_jobs,extra_blocked}`; every other key is the product's.

    What users see is fixed by the core: the `.pth` file is `zzz-<p>-devguard.pth`; every log line is `WARNING <p>_devguard[<guard>] <message>`, a guard's first is `… ACTIVE -- <what it does>`, and a refusal raises `DevGuardBlocked` (an `OSError`) reading `<p>_devguard[<guard>]: <message>`. `<P>_NIX_DEVGUARD` (see [Tool-owned variables](#tool-owned-variables)) is the shell's statement that devguard is on, for the product's own tools; the guard package does not read it.
-   **Adopted:** frappe-nix#112 and odoo-nix#56. The product copies of the core are deleted.
-   **Status:** decided.
-   **Check:** `lib.devguard.check { pkgs, product, interpreters }` runs the core's tests against a stub product on every interpreter the product's presets name, and the merged build refuses a shadowed core file (`lib-devguard`, `lib-devguard-package`). Each product keeps a check that its production environment has no `<p>_devguard`.

### Grafts

-   **Convention:** every package loaded at interpreter start, devguard or not, is grafted with `lib.python.withGrafts { python, env, grafts }`, which writes `zzz-<module, _ as ->.pth` running `import <module>; <module>.install()`. A graft that needs a post-import hook is built with `lib.python.mkGraft { pkgs, name, src }`, which adds the shared `_hook.py`; no graft carries its own copy.
-   **Adopted:** frappe-nix#112 and #151 (devguard, unixsock, nodebuild, benchcli and journald); odoo-nix#56 and #73 (devguard and journald).
-   **Status:** decided.
-   **Check:** the base's `lib-devguard` grafts two packages into one virtualenv and asserts the `.pth` names and that both hooks fire.

## Python environment

Both products build their environment the same way: pyproject-nix, uv2nix and pyproject-build-systems (the product's inputs, not the base's), `sourcePreference = "wheel"`, `mkEditablePyprojectOverlay` for development, and `.pth` grafts. These sections fix the pieces around that ([library](library.md#python-environment)).

### Package fixes

-   **Convention:** a fix for a package that needs a system library lives in `lib.python.overrides { pkgs }`, one pyproject-nix overlay. The product composes it right after uv2nix's overlay and layers its own on top (`composeManyExtensions [ pyproject-build-systems.overlays.default workspaceOverlay (lib.python.overrides { inherit pkgs; }) productOverrides ]`). It covers psycopg2, python-ldap (with the `ldap_r` link fix), lxml, pycups, python-magic, pyvips and cairocffi, and touches only a package the set has. A build fix (headers, pkg-config, setuptools) applies only to a source build, so a wheel's derivation is left as uv2nix made it. A runtime fix (a library's store path where the package dlopens it) patches the installed files, so it reaches a wheel too. The product keeps the fixes only it needs (frappe-nix's mysqlclient, odoo-nix's OCB build and `lxml_html_clean`). `lib.python.packageOverrides { pkgs }` has the same fixes one by one, for a product that exports them to its consumers.
-   **Adopted:** frappe-nix#127 (its `lib.overrides` kept the moved fixes' names as no-ops through 1.x; since 2.0.0 each fails evaluation, naming itself: frappe-nix#212) and odoo-nix#59, which adds a consumer's `extraOverrides` last.
-   **Status:** decided.
-   **Check:** the base's `lib-python-overrides` applies the set to a stub package set. Adoption was shown by each product's production environment derivation being unchanged, except for the fixes new to it.

### Tool interpreter with rich

-   **Convention:** a product's own tooling (a banner, a command line) runs on `lib.python.rich { python, extraPackages ? ps: [ ] }`: nixpkgs' rich, with markdown-it-py's checks off and rich's racy `test_brokenpipeerror` skipped. Tooling built as a Python package of its own depends on that rich (`(lib.python.rich { python }).rich`), so every interpreter that holds the package gets it. This rich is never added to the application's environment.
-   **Adopted:** odoo-nix#59 (its command line, scaffolder and banner) and frappe-nix#205 (frappe-nix-tools, its command-line package). frappe-nix's banner already ran on it through `lib.banner`.
-   **Status:** decided.
-   **Check:** the base's `lib-python-rich` builds it on every preset interpreter, with rich's suite. frappe-nix's `standards-cli` fails evaluation when frappe-nix-tools' rich is not this one.

### Stale lock

-   **Convention:** every virtualenv is wrapped in `(lib.python.lockAudit { workspaceRoot, hasPackage = name: pythonSet ? ${name}; label = "<p>-nix"; lock ? "uv.lock"; relock ? …; }).assertCurrent`, so a declared dependency missing from the lock fails evaluation with `<p>-nix: uv.lock does not cover every declared dependency`, a line per gap naming the member and the requirement, and how to re-lock, instead of uv2nix's `attribute '<name>' missing`.
-   **Adopted:** frappe-nix#127 and odoo-nix#59. In odoo-nix the audit catches a root dependency missing from `uv.lock`, which otherwise builds silently without it; an OCA addon's own `dynamic` requirements are out of its reach.
-   **Status:** decided.
-   **Check:** the base's `lib-python-lock-audit` (an eval check).

### Build dependencies

-   **Convention:** `[tool.uv.extra-build-dependencies]` is derived from `uv.lock`, not kept by hand. Every package the lock has no wheel for gets `setuptools`; the product's `always` adds entries the lock cannot show (a package that is sdist-only elsewhere, a backend other than setuptools). The entries sit between `# >>> <p>-nix: sdist build deps (managed) >>>` and `# <<< <p>-nix: sdist build deps (managed) <<<`, and the relock command runs `lib.python.buildDeps { pkgs, label = "<p>-nix", always }` (`<p>-nix-build-deps update`) after `uv lock`, then locks again. `<p>-nix-build-deps check` fails when the block is out of date.
-   **Adopted:** frappe-nix#127 and odoo-nix#59.
-   **Status:** decided.
-   **Check:** the base's `lib-python-build-deps` runs the tests against both products' lock shapes on every preset interpreter.

### Thread caps

-   **Convention:** the application's environment sets `lib.python.threadCaps` (`OPENBLAS_NUM_THREADS`, `OMP_NUM_THREADS`, `MKL_NUM_THREADS` and `NUMEXPR_NUM_THREADS`, each `1`) everywhere it runs: the development shell, the NixOS services and the containers.
-   **Adopted:** frappe-nix#127 and odoo-nix#59, in all three places.
-   **Status:** decided.
-   **Check:** none.

## JavaScript

A JavaScript target is a directory with a `package.json`: an Odoo addon, a Frappe app or its nested frontend. Both products build them with `lib.node`. The rules are the ones Corepack and frappe/pilot#617 already apply.

### Package manager

-   **Convention:** the manager is chosen in this order:
    1.  `package.json`'s `packageManager` (Corepack's `pnpm@10.4.1+sha512…`);
    2.  its `devEngines.packageManager` (`{ name, version }`). pnpm 12 apps pin through this field, because yarn 1 refuses `packageManager`;
    3.  the lockfile: `pnpm-lock.yaml` → pnpm (also when a derived `yarn.lock` sits beside it), a v1 `yarn.lock` → yarn, `package-lock.json` or `npm-shrinkwrap.json` → npm.

    Each of these is an evaluation error that names the fix:
    -   two lockfiles in one folder, unless they are a `pnpm-lock.yaml` and its derived `yarn.lock`;
    -   a declared manager the lockfile disagrees with;
    -   a yarn berry lock;
    -   a bun lock;
    -   a `packageManager` that names pnpm, in a folder with a derived `yarn.lock`.

    Managers come from nixpkgs, never from Corepack or from pnpm's own version switch. The declared major picks `pnpm_<major>`, a missing major is an error, yarn 1 is `yarn`, and npm is the one node ships. Inside the sandbox, `pnpm_config_pm_on_fail=ignore` stops pnpm 11+ from downloading the version `devEngines` names. Without it, pnpm retries until the build times out.

    **Derived yarn.lock.** An app that also installs outside `lib.node`, on a bench that runs yarn 1, keeps a `yarn.lock` beside its `pnpm-lock.yaml`. Nobody edits that file. `pnpm-to-yarn convert` (`lib.node.pnpmToYarn`, python/pnpm_to_yarn.py) writes it from the pnpm lock, with lockgraph pinned in lib/node/lockgraph.nix, and puts `# derived-from: pnpm-lock.yaml sha256=<the pnpm lock's sha256>` on the line after the header. The conversion drops lockgraph's root entry and the peer suffixes yarn 1 cannot keep, so every transitive spec in the yarn.lock is an exact version. A gate checks the result against the pnpm lock and package.json: the same (name, version) pairs, every spec with its entry, no suffix left. A package whose peer variants depend on different things is refused, since one yarn entry keeps one set of dependencies. `pnpm-to-yarn check` passes only when the file is that conversion, byte for byte; `--verify-install` adds yarn 1's frozen install.

    lib.node reads such a pair as the pnpm lock, and ignores `yarn.lock`, which is for installs outside it. A `yarn.lock` with no marker is an error: delete it, or run `pnpm-to-yarn convert`. One whose marker names an earlier pnpm lock is stale: run `pnpm-to-yarn convert`. A folder with a derived `yarn.lock` declares pnpm with `devEngines.packageManager`, never with `packageManager`, which yarn 1 refuses; the same folder with `packageManager` naming pnpm is an error.
-   **Adopted:** odoo-nix applies it to every addon and module repository with a `package.json` (`lib/node.nix`). frappe-nix applies it to every app with a `pnpm-lock.yaml`, and refuses one with a `yarn.lock` beside it; it accepts a derived `yarn.lock` once it adopts this revision. Its other apps stay on its yarn 1 path: the `node-locks/` fallback, and a leftover `package-lock.json` tolerated beside a `yarn.lock`.
-   **Status:** partial, until frappe-nix's yarn apps go through `lib.node.detect` as well. Two lockfiles in one folder stay an error except a derived pair, so it is a breaking change for a bench that has any other pair.
-   **Check:** the base's `lib-node` checks detection on every fixture, and that python/node.py agrees with `lib.node.detect` on all of them. The base's `lib-pnpm-to-yarn` checks the conversion and the gate on a fixture, with the pinned lockgraph and on every preset interpreter, and runs the command once on it.

### Offline install

-   **Convention:** every install is frozen, offline and `--ignore-scripts`. No hash is kept by hand: each manager fetches tarballs by the hashes its own lockfile records.
    -   **npm:** nixpkgs' `importNpmLock`.
    -   **yarn 1:** `lib.node.yarnLock`, from frappe-nix's yarn.lock reader.
    -   **pnpm:** pnpm2nix-nzbr's `processLockfile`, which the product passes in as a `flake = false` input. Two caveats:
        -   pnpm2nix reads the lock through import-from-derivation, for pnpm targets only. A CI step that runs `nix flake check --no-build` has to realise it first.
        -   pnpm 11+ writes two YAML documents into one lockfile when `devEngines` pins pnpm. Only the last (the project's) is read.

    A node_modules derivation's source is only the manifests: `package.json`, the lock, `.npmrc`/`.yarnrc`/`.pnpmfile.cjs`/`pnpm-workspace.yaml`, and each workspace member's `package.json`. An edit to code therefore never reinstalls.

    Workspace members are installed once, with the root whose lock lists them: an `importers:` key in pnpm's lock, or a match in `workspaces` for yarn and npm. A folder with dependencies, no lockfile of its own and no root is lockless, and the product decides what happens to it: frappe-nix's `node-locks/`, an error in odoo-nix.

    A product's per-target overrides (`nodeOverrides`) are merged into the derivation for a package that cannot do without its install script.
-   **Adopted:** odoo-nix, for npm, yarn 1 and pnpm. frappe-nix, for pnpm through `lib.node.modules`. Its yarn 1 install uses `lib.node.yarnLock`, which is its own former `lib/yarn-lock.nix`. The pnpm2nix input is in both.
-   **Status:** partial: frappe-nix installs its yarn apps with its own derivation over `lib.node.yarnLock`, not `lib.node.modules`.
-   **Check:** the base's `lib-node` builds a node_modules offline for npm, yarn 1, pnpm, and a pnpm 12 workspace with a devEngines pin newer than nixpkgs' pnpm.

### Build

-   **Convention:** only a target with a `build` script is built: one in the target itself, or, if the target has none, in each workspace member that has one. A root's build script builds the whole workspace, so the members' scripts are not run as well. The build runs `<manager> run build` with node_modules linked in entry by entry, so a bundler can write next to its packages. The result is the target's tree without node_modules. Where the outputs go is the target's own configuration. Without a build script, the Nix build does nothing, not even an install.

    The dev shell installs every target with `lib.node.command`'s `install`: online, frozen, and skipped when the manifests are unchanged, or in CI mode. A target with dependencies and no lockfile is refused there only if it builds, as in Nix. One that builds nothing, such as a third-party addon's lint tooling, is skipped without a word. It also runs `watch` scripts as a process (`watch`). Frappe's `*.bundle.js` convention stays inside `bench build`. Odoo has no file-name convention; its addons put outputs in `static/dist/`.
-   **Adopted:** odoo-nix lays each build into `builtOdoo`, and into a whool-packaged addon's wheel, because Odoo finds the wheel first. It runs the shell's `install`, `node-watch` (`watch.node`) and `odoo module build`. frappe-nix keeps `bench build`. Its dev shell installs a pnpm app with `pnpm install --frozen-lockfile` from its own installer, and frappe-nix-node-verify skips it.
-   **Status:** partial: frappe-nix's dev shell installer is its own, with the same manager rule, not `lib.node.command`.
-   **Check:** the base's `lib-node`. odoo-nix's `node-*` and `node-built`, and frappe-nix's `node-pnpm` and `node-modules`.

## Scaffolder

frappe-nix's `frappe-init` and odoo-nix's `odoo-init`, both Python since frappe-nix#108 and odoo-nix#71.

### Version flag

-   **Convention:** `--version`. The old names were aliases through 1.x, and are usage errors since each product's 2.0.0.
-   **Adopted:** frappe-nix#108 (`--frappe-version`, a usage error naming `--version` since 2.0.0: frappe-nix#212) and odoo-nix#71 (`--series`, a usage error since its 2.0.0: odoo-nix#99).
-   **Status:** decided.
-   **Check:** `command-flags` (`lib.checks.commandFlags`, through [`lib.checks.conventions`](#tests)): the scaffolder's `--help` lists `--version`. It does not check the old names.

### Flags

-   **Convention:** both scaffolders have `--dry-run`, `--skip-lock`, `-y/--yes`, `--commit`, `--force`, `--name`, and migrating an existing tree. frappe-nix's `--site` is `--default-site`.
-   **Adopted:** frappe-nix#108 (`--site`, a usage error naming `--default-site` since 2.0.0: frappe-nix#212) and odoo-nix#71 (with `--migrate`, `--init` and `--db`).
-   **Status:** decided.
-   **Check:** `command-flags` (`lib.checks.commandFlags`, through [`lib.checks.conventions`](#tests)): the scaffolder's `--help` lists `--dry-run`, `--skip-lock`, `-y`, `--yes`, `--commit`, `--force`, `--name` and `--migrate`. The mode guard and the exit codes are each product's scaffolder tests'.

### Exit codes

-   **Convention:** one table in both: 0 done (or a dry run finished); 1 an error with no more specific code; 2 an initialisation into a directory that is not empty, without `--force`; 4 a `flake.nix` (or, in odoo-nix, a `pyproject.toml`) that is not the product's is in the way; 5 the framework version is missing, unknown or unsupported; 6 the directory is not the shape the mode needs, or the confirmation was declined; 7 there is nothing to migrate; 8 the tree is inside another git repository. There is no 3. odoo-nix adds 130 for an interrupt.
-   **Adopted:** frappe-nix#108 and odoo-nix#71. Each product's scaffolder reference documents its table.
-   **Status:** decided.
-   **Check:** partly: each product's scaffolder tests assert the code for each failure they reach.

### Presets file

-   **Convention:** one schema: `{label, branch, python, requiresPython}`, with `nodejs` and `overrideDependencies` optional.
-   **Adopted:** frappe-nix has `{label, branch, python, nodejs, requiresPython, overrideDependencies}`. odoo-nix#71 has `{label, branch, python, requiresPython}`, for 18.0, 19.0 and 20.0 (odoo-nix#75).
-   **Status:** decided.
-   **Check:** not yet in the base.

### Seeds

-   **Convention:** both scaffolders seed `secrets/README.md` and print a warnings summary.
-   **Adopted:** frappe-nix#108 and odoo-nix#71.
-   **Status:** decided.
-   **Check:** each product's dry-run tests list the seeded files.

### Next steps

-   **Convention:** the same closing wording in both, naming each product's own command: restore when secrets are declared, otherwise provision.
-   **Adopted:** odoo-nix#71 suggests `odoo db restore <db>` or `odoo db provision`. frappe-nix suggests `bench restore` or `bench provision` (frappe-nix#166).
-   **Status:** decided.
-   **Check:** no; wording is reviewed.

## Flake

### Systems

-   **Convention:** `x86_64-linux`, `aarch64-linux` and `aarch64-darwin`. No `x86_64-darwin`, which nixpkgs 26.11 dropped.
-   **Adopted:** both (frappe-nix#123).
-   **Status:** decided.
-   **Check:** not yet in the base.

## Development shell

The leaf pieces inside both devenv modules ([library](library.md#development-shell)), adopted in frappe-nix#130 and odoo-nix#62. The modules themselves stay in the products.

### Ports

-   **Convention:** every TCP port the shell binds is a base the product picks plus one offset, 0 to 899, a hash of the project's `name` (`sha256(name)[0:4] mod 900`), taken from `lib.ports`. A linked worktree (`.git` a file) salts the hash with its path when `ports.worktreeSalt` is on. `<P>_NIX_PORT_OFFSET` picks another offset for one shell and wins over `ports.offset`; a value outside 0 to 899 is ignored with a warning. The devenv module declares its `ports` tree with `lib.ports.options` (see [The development shell option tree](#the-development-shell-option-tree)); the bases stay the product's (frappe-nix: web 8000, MariaDB 3306, socket.io 9000, Mailpit 19000 to 21000; odoo-nix: HTTP 10000, gevent 11000, PostgreSQL 12000, Mailpit 13000 and 14000), clear of each other so a bench and a project never meet.
-   **Runtime leases:** what `lib.ports` gives is the *preferred* port. devenv's port allocator is the identity under the flake integration, so two copies of one project (CI checkouts, which are never linked worktrees, or two clones) prefer the same ports, and nothing evaluated can move a taken one. A product may lease its ports when `devenv up` starts: a first process claims each preferred port host-wide for the project's lifetime and moves past a taken one, or refuses it where `ports.strict` says so (`<P>_NIX_STRICT_PORTS` at run time), and writes the ports in force to `$DEVENV_RUNTIME/<p>-nix/ports.json`. Consumers then read that file, not the evaluated values. A product that commits a port (frappe-nix's bench mode, whose `webserver_port` is in `common_site_config.json`) is strict by default.
-   **CI jobs:** a product that does not lease can still keep jobs that share a self-hosted host apart: the `port-offset` action (`.github/actions/port-offset`) runs before the step that enters the shell and exports `<P>_NIX_PORT_OFFSET`, the first offset from a hash of the run and runner whose ports nothing on the host holds. Two jobs choosing in the same moment can agree only when their hashes do (1 in 900). odoo-nix's `odoo-test.yml` is the first to use it (odoo-nix#166 carries the same step inline).
-   **Adopted:** both take `lib.ports` (frappe-nix#130; odoo-nix#58 and #62, which ended its fixed ports). frappe-nix leases its nginx and Mailpit ports at `devenv up` (frappe-nix#144): app mode moves, bench mode refuses. odoo-nix uses the evaluated ports as they are.
-   **Status:** decided. Leasing is a product's choice.
-   **Check:** the base's `lib-ports`, which holds both products' ports as golden values.

### CI mode

-   **Convention:** `<P>_NIX_CI` set to anything but empty, `0` or `false` puts the shell in CI mode, read when enterShell runs: `PC_TUI_ENABLED=0` and `DEVENV_IN_DIRENV_SHELL=true` are exported first, the interactive steps (node installs, the sources report) are skipped, and the banner is one line, `<p>-nix: CI mode (<name>[, <details>])`. Snippets from `lib.ciMode { label, envPrefix }`.
-   **Adopted:** frappe-nix#130 (`FRAPPE_NIX_CI`) and odoo-nix#62 (`ODOO_NIX_CI`).
-   **Status:** decided.
-   **Check:** the base's `lib-ci-mode` runs the snippets; a product's own check asserts its enterShell uses them.

### Sources

-   **Convention:** source repositories are git submodules, and one command handles them, `lib.sources.command` (`<p>-nix-sources`). Shell entry runs `enter`: a submodule this clone has never set up is checked out once, as a partial clone (`--filter=blob:none`, or `tree:0` for a path the product names treeless) of the branch `.gitmodules` pairs it with and no other (`--single-branch`), falling back to the remote's default branch; one set up before and now missing is reported, never brought back. Every entry also fetches a pin a partial clone lacks before git asks for it lazily, merges a partial clone's packs geometrically, sets `fetch.recurseSubmodules=false`, and gives a shallow clone its paired branch's history in place. The scaffolder's first clone is `clone` (or `clone()`, imported). Messages are `<p>-nix: …` on stderr, and entry always exits 0. The product passes its scope (frappe-nix `[ "apps" ]`, odoo-nix every submodule), whether checkouts recurse (odoo-nix), its treeless paths (odoo-nix's core), and the update and remove commands its hints name. A person whose flake Nix cannot read runs `repair`, from the product's flake (`nix run github:<product>#repair`), because Nix cannot evaluate the project's own flake in that state: it brings back removed submodules, checks out nested ones and deepens shallow ones, and exits 0 only if Nix then reads the flake.
-   **Adopted:** frappe-nix#130 and #131, and odoo-nix#62. Both products' bash copies are deleted.
-   **Status:** decided.
-   **Check:** the base's `lib-sources` runs one suite in both products' shapes on every preset interpreter.

### Database copy-on-write

-   **Convention:** on btrfs, the development database's datadir has copy-on-write off (`chattr +C`), from `lib.dbNocow { pkgs, label, strategy, server }` (`<p>-nix-db-nocow`). `prepare` runs on shell entry before the server starts: with `strategy = "datadir"` (MariaDB) it creates and marks the directory; with `"parent"` (PostgreSQL, whose initdb runs only when the datadir is missing) it marks the parent until initdb has made the datadir, then clears it. A datadir already holding data is reported with the command that fixes it, `migrate`, which refuses while the server runs (`server = "cmdline"`, a process with `--datadir=<dir>`; `"pidfile"`, a live `postmaster.pid`). Off btrfs both are silent no-ops, and `migrate` says so before looking for a server. Linux only.
-   **Adopted:** frappe-nix#130 (`datadir`) and odoo-nix#62 (`parent`).
-   **Status:** decided.
-   **Check:** the base's `lib-db-nocow` in both strategies, on whatever filesystem the builder has, and by hand on the other (`TMPDIR=<dir> bash tests/db-nocow.sh …`).

### Banner

-   **Convention:** the shell's banner is `lib.banner.command`, rendered with rich (on `lib.python.rich`, never the application's environment) from one JSON spec the product writes at evaluation: `title`, `commands`, `urls`, `facts`, `guard` (`enable`, `egress.{enable,allow}`, `mail.{enable,url,incoming}`) and `notes`. A fact known only when the shell starts is an `@name@` placeholder filled by `--var name=value` (`lib.banner.script`'s `vars`). Nothing in the spec is rich markup. The devguard lines read the same in both: `devguard OFF — nothing stops a restored database from reaching production`, `Egress: outbound connections blocked (allowed: …)`, `Mail: ALL outgoing email → Mailpit (…)`.
-   **Adopted:** frappe-nix#130 and odoo-nix#62.
-   **Status:** decided.
-   **Check:** the base's `lib-banner`.

## Command line

### Command layout

-   **Convention:** every command lives under the product's umbrella command, `bench` or `odoo`. frappe-nix's `bench` mirrors Frappe's: what it does not handle itself it passes through to the bench's own, so the commands Frappe's documentation types, and those the bench's apps add, work unchanged. frappe-nix's `provision-site` is `bench provision`; the old name was an alias through 1.x, and 2.0.0 removed it.
-   **Adopted:** odoo-nix has everything under `odoo` (`db`, `module`, `project`, `ui`). frappe-nix has `bench provision` under `bench` (frappe-nix#166), and `provision-site`, its 1.x alias, is gone since 2.0.0 (frappe-nix#212).
-   **Status:** decided.
-   **Check:** not yet in the base.

### Menu

-   **Convention:** the umbrella's `ui` (`bench ui`, `odoo ui`) opens the dev shell's TUI, `lib.tui` (python/devtui), on its own interpreter (`lib.python.textual`), never the application's. Its tabs: Home (the banner's spec, with the stack's state and the site's link), Stack (process-compose's processes and logs; start, stop and restart one; start the stack detached; rebuild, which stops it and starts it again from a re-evaluated shell), Commands (the product's command tree as forms) and Store (what the product can add: OCA modules and stacks, Frappe apps). The TUI is a front end: every change is a command line of the product's own, shown before it runs and streamed while it does, so the command line stays the one implementation. Without a terminal it says so and exits 2; when its terminal goes away, SIGHUP or not, it exits 1. In odoo-nix a bare `odoo` at a terminal opens it too; a bare `bench` stays bench's help. The command that adds what the store lists, given no arguments at a terminal, opens the store alone (`--only store`) as its picker: `odoo module add`, `bench install-app`.
-   **Adopted:** odoo-nix#111 (`odoo ui`; the store over data/oca-modules.json and data/oca-bundles.json) and frappe-nix#203 (`bench ui`; in a bench, the store over frappe-nix-tools' frappe-apps.json, refreshed weekly from the marketplace registry and the frappe organisation).
-   **Status:** decided.
-   **Check:** the base's `lib-tui` (the app driven headless against a fake process-compose); each product's `tui` drives its own spec and plugin.

### Source management

-   **Convention:** add and remove a source repository in both.
-   **Adopted:** frappe-nix has `bench get-app`, `bench remove-app`, `bench new-app` and `bench rename-app` (frappe-nix#131). odoo-nix has `odoo module add`, `odoo module add-bundle` and `odoo module remove` (odoo-nix#72).
-   **Status:** decided.
-   **Check:** not yet in the base.

### Relock

-   **Convention:** one consumer-facing relock command in both, run from the shell. A product also offers it as a flake app (`nix run .#relock`) for a project whose shell cannot evaluate because its lock is stale.
-   **Adopted:** frappe-nix#150: `relock` in the shell and `nix run .#relock` are one program (`--uv-only`, `--node-locks`); `update-deps` and `bench update` call it. odoo-nix#82: `odoo project relock`, with the workspace lock in Python. odoo-nix#115: `nix run .#relock` in a project runs the same code with the same configuration, without evaluating the shell; odoo-nix's own fixture re-lock is `.#relock-fixtures`.
-   **Status:** decided.
-   **Check:** not yet in the base. Each product checks its own: frappe-nix's `relock`, and odoo-nix's `relock` and `relock-stale-lock` (odoo-nix#115), which shows the app evaluates over a stale lock where the shell does not.

## Production

The pieces in the NixOS modules ([library](library.md#production)), adopted in frappe-nix#151 and odoo-nix#73.

### Migrate on deploy

-   **Convention:** shared: the `migrate.{enable,snapshot,rollbackOnFailure,snapshotRetention}` options (defaults `true`, `true`, `true`, `3`), the snapshot flow, and verifying the snapshot before migrating. Product-specific: what is left running after a failed migrate. frappe-nix keeps serving in Frappe's native maintenance mode. Odoo has no maintenance mode, and serving a half-migrated schema is not safe, so odoo-nix stops the service.

    The options are `migrate = lib.nixos.migrate.options { what, dumpTool, where };` in the product's option tree; a product adds its own beside them (frappe-nix's `maintenanceMode` and `offline`, odoo-nix's `full` and `timeout`). The unit's `ExecStart` is `lib.getExe (lib.nixos.migrate.script { ... })`, which runs python/migrate.py's flow for one target with the product's executables:

    | Step | Argument | Contract |
    | --- | --- | --- |
    | check | `check` (optional) | Exit 0 to migrate, 100 when there is nothing to do (it prints why), anything else is an error before anything changed. frappe-nix: the build marker and the uninstalled-site guard. |
    | snapshot | `snapshotDir`, `prefix` (default `premigrate-<target>`), `extension`, `dump` | `dump` writes to stdout; the file is `<prefix>-YYYYmmdd-HHMMSS<extension>`, 0600 from its first byte, in a directory made and kept 0700. A failed or empty dump is removed and stops the deploy before it migrates. |
    | verify | `verify` | `verify SNAPSHOT` exits 0 when the dump is whole. One that does not is removed and stops the deploy. `lib.nixos.migrate.verifiers.mysqldump { pkgs, compressed ? true }` (gzip's check and mysqldump's closing `-- Dump completed` line) and `.pgRestoreList { pkgs, postgresql }` (`pg_restore --list`). |
    | migrate | `migrate` | The migration. frappe-nix's turns maintenance mode on first. |
    | success | `onSuccess` (optional) | After a migration that exited 0; a failure here is a warning. Then the newest `snapshotRetention` snapshots are kept. frappe-nix: maintenance mode off, write the marker. |
    | rollback | `restore` | With `rollbackOnFailure`: `restore SNAPSHOT` puts the database back as the dump has it (frappe-nix: drop every table, then load the dump; odoo-nix: drop and recreate the database, then `pg_restore`). |
    | failure | `onFailure` (optional) | After the rollback, with `MIGRATE_EXIT` and `MIGRATE_ROLLBACK` (`restored`, `failed`, `none`). The unit then exits with the migration's status. |

    Every step runs with `MIGRATE_TARGET` and, once there is one, `MIGRATE_SNAPSHOT`. Messages are `<label>(<target>): …` on stderr, with a `<N>` syslog prefix when stderr is the journal, so a failed migrate is found at `journalctl -p err`. Failed migrations keep their snapshots; only a success prunes.

    The failure behaviour is wiring, not an argument to the flow: frappe-nix's migrate unit is `RemainAfterExit` and the services only order after it, and its migrate and `onFailure` steps leave maintenance mode on; odoo-nix's `odoo.service` `Requires=` a migrate unit without `RemainAfterExit`, so every start of Odoo migrates first and a failure keeps it down. A product whose own migrate tool decides in-process when a snapshot is due (odoo-nix's `odoo db migrate`, which snapshots only when its plan is not empty) vendors python/migrate.py and python/journald.py (`lib.nixos.migrate.modules`) and calls `Runner.take()`, `restore()` and `prune()`, or gives the flow a `check` that runs its change detection.
-   **Adopted:** frappe-nix#151 runs the flow (`lib.nixos.migrate.script`, `verifiers.mysqldump`). odoo-nix#73 vendors the modules and subclasses `Runner` inside `odoo db migrate`.
-   **Status:** decided.
-   **Check:** the base's `lib-nixos` evaluates the options and the flow's configuration in a stub product; `lib-nixos-migrate-flow` runs the flow's unit tests on every preset interpreter; `lib-nixos-migrate` runs it in a VM against MariaDB and PostgreSQL, in both products' failure shapes. Each product's VM test covers its own steps.

### Production secrets

-   **Convention:** secrets reach units through `LoadCredential`, and init runs as the service user. `environmentFiles` in both.
-   **Adopted:** frappe-nix always used `LoadCredential` and gained `services.frappe-nix.environmentFiles` (frappe-nix#151). odoo-nix#73 moved init to the service user with `LoadCredential`; it already had `environmentFiles`.
-   **Status:** decided.
-   **Check:** not yet in the base. Each product's module-evaluation tests inspect the units.

### Database logging

-   **Convention:** `database.slowQueryMs` in both.
-   **Adopted:** frappe-nix#151; odoo-nix#73. odoo-nix's `logging.slowQueryMs` was an alias through 1.x, and is refused since its 2.0.0, naming `database.slowQueryMs` (odoo-nix#99).
-   **Status:** decided.
-   **Check:** not yet in the base.

### Unit hardening

-   **Convention:** every unit a product defines gets `lib.nixos.hardening { readWritePaths, profiles ? [ ], addressFamilies ? [ AF_UNIX AF_INET AF_INET6 ], capabilities ? [ ], overrides ? { } }` merged into its `serviceConfig`, behind `services.<p>-nix.hardening.enable`. The baseline (`lib.nixos.hardening.baseline`) is `NoNewPrivileges`, `PrivateTmp`, `PrivateDevices`, `ProtectSystem=strict` with the unit's `ReadWritePaths`, `ProtectHome`, `ProtectKernelTunables`, `ProtectKernelModules`, `ProtectKernelLogs`, `ProtectControlGroups`, `ProtectClock`, `ProtectHostname`, `ProtectProc=invisible`, `RestrictNamespaces`, `RestrictRealtime`, `RestrictSUIDSGID`, `LockPersonality`, `MemoryDenyWriteExecute`, `RemoveIPC`, an empty `CapabilityBoundingSet` and `AmbientCapabilities`, `SystemCallArchitectures=native`, and `SystemCallFilter=@system-service ~@privileged` failing with `EPERM`. Each value is a `mkDefault`, so a host can relax one key on one unit; `ReadWritePaths` is a plain list, so a host's paths add to the product's.

    `hardening.enable` was off through 1.x, because the sandbox can refuse something a running deployment does today, and is on by default since each product's 2.0.0 (odoo-nix#99, frappe-nix#212). Off, a unit gets none of these keys.

    There is **no `UMask=0077`**, here or in any unit: units that write state also write files nginx serves through the service group (Frappe's Website Theme CSS, frappe-nix#83; Odoo's filestore under `xSendfile`, odoo-nix#51). Private files get their modes where they are written, as the migrate snapshots do.

    A unit names what it legitimately needs, and documents it next to the call:

    | Need | How | Who |
    | --- | --- | --- |
    | A JIT (W+X memory) | `profiles = [ "jit" ]` | Node (frappe-nix's socketio); odoo-nix's Odoo units |
    | Headless Chromium | `profiles = [ "chromium" ]`: the JIT, `capset` (each child drops its capabilities, even under `--no-sandbox`), user namespaces, `AF_NETLINK` | frappe-nix's units that render PDFs, with `chromium.enable` |
    | wkhtmltopdf | `profiles = [ "wkhtmltopdf" ]`: QtWebKit's JIT | frappe-nix's units that render PDFs, with `wkhtmltopdf.enable`; odoo-nix's Odoo units |
    | Only unix sockets | `addressFamilies = [ "AF_UNIX" ]` | a unit that reaches its database over its socket alone |
    | Still runs as root | `capabilities = [ ... ]`, which also lets `@privileged` calls through the filter | none today: odoo-nix's `odoo-init` runs as the service user since odoo-nix#73 ([Production secrets](#production-secrets)) |
    | Anything else | `overrides = { <key> = <value>; }`, with a comment saying why | |

    `ProtectSystem=strict` leaves `/run` writable, so a socket directory needs no `ReadWritePaths` (its mode is the gate: [Unix sockets](#unix-sockets)); a state directory does. A path in `ReadWritePaths` must exist when the unit starts; create it with tmpfiles.
-   **Adopted:** frappe-nix#151 and odoo-nix#73, opt-in through 1.x. On by default in odoo-nix's 2.0.0 (odoo-nix#99) and in frappe-nix's (frappe-nix#212).
-   **Status:** decided.
-   **Check:** the base's `lib-nixos` evaluates the baseline, the profiles and the overrides in a stub product, and asserts no unit has a `UMask`. `lib-nixos-hardening` runs Python with a ctypes callback, Node, headless Chromium and wkhtmltopdf under it in a VM, and shows the baseline refuses a JIT and a root unit keeps only the capabilities it names. A product's VM tests run its units under the default, so with hardening on (frappe-nix#212).

### Unix sockets

-   **Convention:** a socket lives in a directory of its own (never straight in a shared directory such as `/run`, `/var/lib` or `/`, since its tmpfiles rule would re-own that directory), created by tmpfiles and owned by the service user and group: `0750` when the service creates the socket and a peer in the group (nginx) only connects, `0770` when a peer creates its own socket there too (nginx's listen socket). The socket file's own mode gates nothing, since nginx chmods its listen sockets to `0666`. `lib.nixos.unixSocket { user, group, sockets = [ { option, path, peerCreates ? false, example ? … } ] }` returns `{ assertions, tmpfiles, directories }`: one assertion per socket option (`<option> must be an absolute path inside its own directory (e.g. …), not directly in /run: the directory's mode is what keeps the socket private.`), one tmpfiles rule per directory, and the directories. An unset path (`""` or `null`) is skipped.
-   **Adopted:** frappe-nix#151 (gunicorn's and socketio's directories `0750`, nginx's `0770`) and odoo-nix#73 (nginx's socket) and #104 (Odoo's HTTP and longpolling sockets, `0750`).
-   **Status:** decided.
-   **Check:** the base's `lib-nixos` (the rules and the messages) and `lib-nixos-migrate` (the modes on a running system, with nginx connecting through them).

### nginx

-   **Convention:** nginx logs to the journal:

    -   the access log as `journal_json`, one JSON object per request with `time`, `site`, `method`, `uri`, `status`, `bytes`, `request_time`, `upstream_time`, `remote_addr`, `user_agent` and `referer`, under `SYSLOG_IDENTIFIER=nginx_access`: `services.nginx.commonHttpConfig = lib.nixos.nginx.accessLog cfg.logging.accessLog;` (`access_log off;` when false). `lib.nixos.nginx.journalJsonFormat` is the `log_format` line, and `journalJsonFields` its fields;
    -   the error log over syslog, so it keeps its severity: `services.nginx.logError = lib.mkDefault lib.nixos.nginx.errorLog;` (at `error`; `errorLogAt <level>` for another).

    A virtual host that listens on a unix socket behind a Cloudflare tunnel adds `lib.nixos.nginx.cloudflareRealIp` (`set_real_ip_from unix:; real_ip_header CF-Connecting-IP;`) to its `extraConfig`, never on a TCP listener, and each of its locations turns `recommendedProxySettings` off and adds `lib.nixos.nginx.socketProxyHeaders` (`X-Forwarded-Proto https`, since TLS ended at the connector).
-   **Adopted:** frappe-nix#151 and odoo-nix#73. The product copies are deleted, and odoo-nix's error log moved from stderr to syslog.
-   **Status:** decided.
-   **Check:** the base's `lib-nixos` (the configuration text) and `lib-nixos-migrate` (the client address from the header in the access log, and an upstream error at priority err).

### nginx configuration

-   **Convention:** a product builds its nginx configuration from `lib.nixos.nginx`, so the TCP and unix-socket shapes are the same in both:

    -   `services.nginx = lib.nixos.nginx.serviceDefaults { accessLog = cfg.logging.accessLog; } // { upstreams = …; virtualHosts = …; };` turns nginx on with the recommended proxy and gzip settings and the two logs above;
    -   an upstream is `lib.nixos.nginx.upstream { socketPath, port, address ? "127.0.0.1" }`: the unix socket when the application listens on one, `address:port` otherwise;
    -   a virtual host starts from `lib.nixos.nginx.vhost { socketPath, extraConfig ? "" }`, which listens on the socket and adds `cloudflareRealIp` when `socketPath` is set and keeps nginx's default listeners otherwise;
    -   a location that proxies to the application is `lib.nixos.nginx.proxy { pass, viaSocket, websockets ? false, extraConfig ? "" }`. Behind a socket listener it sets `socketProxyHeaders` in place of the recommended settings, ahead of its own lines; `websockets` is NixOS's `proxyWebsockets`;
    -   the location an `X-Accel-Redirect` lands on is `lib.nixos.nginx.internal { alias | extraConfig }`, so a client's own request for that path is a 404 (Frappe's `/protected/`, Odoo's `/web/filestore/` under `x_sendfile`).

    The whole chain can be unix sockets: a tunnel connector to nginx's listen socket, nginx to the application's. Each socket follows [unix sockets](#unix-sockets).
-   **Adopted:** frappe-nix#199 and odoo-nix#104. odoo-nix's application side needs its `odoo_socket` graft, since Odoo binds TCP only.
-   **Status:** decided.
-   **Check:** the base's `lib-nixos` (each helper's output, and the stub product built from them) and `lib-nixos-migrate` (the stub served through them, on sockets end to end).

### NixOS module path

-   **Convention:** `services.frappe-nix` and `services.odoo-nix`. These match the devenv and flake-parts roots (`frappe-nix.*`, `odoo-nix.*`) and cannot collide with a future nixpkgs module.
-   **Adopted:** frappe-nix#123. `services.frappe` was an alias through 1.x, and is refused since 2.0.0 (frappe-nix#212). odoo-nix always used `services.odoo-nix`.
-   **Status:** decided.
-   **Check:** `option-paths` (`lib.checks.optionPaths`, through [`lib.checks.conventions`](#tests)): `services.<p>-nix.enable` and `services.<p>-nix.package`.

### Framework config blocks

-   **Convention:** `settings` wherever a block becomes the framework's config file, following [NixOS RFC 42](https://github.com/NixOS/rfcs/blob/master/rfcs/0042-config-option.md):
    -   `settings` is a submodule whose `freeformType` is the file's `pkgs.formats` type: `pkgs.formats.json` for frappe-nix's `site_config.json`, and `pkgs.formats.ini` for odoo-nix's `odoo.conf`, by section (`settings.options.<key>`), as nixpkgs' `services.odoo` has it.
    -   Keys inside `settings` use the framework's own spelling (`host_name`, `db_name`), declared or not, so `settings` is a one-to-one picture of the file.
    -   The module sets the keys it computes in `config.…settings`, at `mkDefault` where a user may change them and at normal priority, with a comment, where the module depends on the value. Reading `settings` therefore shows the effective file (minus secrets), and a user's value wins without `mkForce`.
    -   Only a few valuable keys (RFC 42 Part 2: mandatory or commonly set) are declared as typed sub-options; the module's own typed options (ports, workers, database) set their keys rather than being declared twice.
    -   Secrets never go in `settings`: frappe-nix has `settingsFiles` and `encryptionKeyFile`, odoo-nix `adminPasswordFile` and `environmentFiles`, both read through `LoadCredential`.
-   **Adopted:** frappe-nix#123 (`settings` and `settingsFiles`; the old `extraConfig` and `extraConfigFiles` were aliases through 1.x, and are refused since 2.0.0: frappe-nix#212), frappe-nix#177 (`sites.<fqdn>.settings` freeform JSON). `db_name` and `db_type` warned when they differed from `database.name` through 1.x; since 2.0.0 the module owns them, and a different value is an error naming `database.name` (frappe-nix#212). odoo-nix#57 and #58 (`odooConf.*` moved to `settings`, and its port keys to `ports.*`), odoo-nix#91 (`settings` freeform INI by section). The old `odooConf` and the flat `settings.<key>` form were aliases through 1.x, and are refused since odoo-nix's 2.0.0 (odoo-nix#99). odoo-nix 2.0.0 made the development shell's `settings` the same INI block; it was a typed camelCase tree (`settings.dbName`), and its old keys now fail with an error naming where each went.
-   **Status:** decided.
-   **Check:** `config-blocks` (`lib.checks.configBlocks`, through [`lib.checks.conventions`](#tests)): each block the product lists is named `settings` and is a submodule whose `freeformType` is the format's type. Types cannot be compared, so it compares their names and descriptions. A block names its module (`shell` or `nixos`), its path under the product's root there, and the format with the arguments its description shows. A product lists each of its blocks, in both modules. odoo-nix's INI writes a list as one value:

    ```nix
    settings = [
      { module = "shell"; path = [ "settings" ]; format = "ini"; args.listToValue = odooIni.toIniValue; }
      { module = "nixos"; path = [ "settings" ]; format = "ini"; args.listToValue = odooIni.toIniValue; }
    ];
    ```

### Identity options

-   **Convention:** the project identity is `name` in both (`frappe-nix.name`, `odoo-nix.name`). It is a slug: it seeds the port hash and names container images, systemd scopes and log messages. Each devenv module sets devenv's own top-level `name` with `mkDefault cfg.name`. The default tenant keeps the framework's word: frappe-nix's `defaultSite` (Frappe's `default_site`), and odoo-nix's `dbName` (Odoo's `db_name`). The scaffolder's `--name` sets the identity in both, and frappe-nix's `--default-site` the default site. Production keeps nixpkgs' shapes: frappe-nix's `sites.<fqdn>` (as `services.wordpress.sites`), odoo-nix's `domain` (as `services.odoo.domain`). In frappe-nix, the word site means only what Frappe means by it: a tenant of the bench.
-   **Adopted:** frappe-nix#123 (`benchName` and `siteName`) and odoo-nix#57 (`projectName`). The old names were aliases through 1.x, and are refused since each product's 2.0.0 (odoo-nix#99, frappe-nix#212). odoo-nix's production host name is `services.odoo-nix.nginx.domain`, not `domain`. It lists `services.odoo-nix.domain` in `optionPaths.exceptions` (odoo-nix#122) until [odoo-nix#121](https://github.com/Avunu/odoo-nix/issues/121) adds it or this section names `nginx.domain`.
-   **Status:** partial: odoo-nix's `domain`.
-   **Check:** `option-paths` (`lib.checks.optionPaths`, through [`lib.checks.conventions`](#tests)) for `name`, and for the default tenant in the development shell and in production, which a product names, as `tenant = { shell = "defaultSite"; nixos = "sites"; }`. Each product's tests assert the old names are refused (frappe-nix's `tests/removed.nix`, from frappe-nix#212; odoo-nix's `tests/removed-eval.nix`, from odoo-nix#99).

## Logging

### Journald enablement

-   **Convention:** journald formatting is always on when stderr is the journal, loaded through a `.pth` graft built with `lib.journald.mkGraft { pkgs, name, src }` (`<p>_journald`), which puts the post-import hook (`_hook.py`) and the formatter core (`_journald.py`) beside the product's tree. The product's `install()` does nothing unless `_journald.journal_stream()`: `JOURNAL_STREAM` names stderr's own device and inode, which an inherited variable on a redirected stderr does not. It ships to production as well as development, inert wherever stderr is not the journal. A command line that logs to the journal itself vendors `lib.journald.module`.
-   **Adopted:** frappe-nix#151 and odoo-nix#73, which retired its sitecustomize shim. `services.odoo-nix.logging.journald` did nothing through 1.x, and is refused since odoo-nix's 2.0.0 (odoo-nix#99).
-   **Status:** decided.
-   **Check:** the base's `lib-journald` grafts a stub product and points `JOURNAL_STREAM` at a file, on every preset interpreter.

### Journald vocabulary

-   **Convention:** every unit carries `LogExtraFields` `APP_SERVICE=<role>`, plus `APP_SITE=<site or database>` when it serves exactly one, and a unit the product defines has `SyslogIdentifier=<p>-<role>`; an upstream unit the product only enables (the database, Redis, nginx) keeps its own identifier. `serviceConfig = { ... } // lib.journald.fields { prefix = "<p>"; role; site ? null; identifier ? … };` writes them, and refuses a role not in the list. The roles (`lib.journald.roles`):

    | Role | Unit |
    | --- | --- |
    | `runtime` | frappe-nix's unified runtime (web, realtime, jobs, scheduler) |
    | `web` | the HTTP server: gunicorn, `odoo.service` |
    | `worker` | a background-job worker |
    | `scheduler` | the scheduler |
    | `socketio` | the realtime server |
    | `init` | setup before anything else starts |
    | `migrate` | migrate on deploy |
    | `db` | the database server |
    | `redis` | Redis |
    | `nginx` | nginx |

    A unit that needs telling apart within its role passes `identifier` (frappe-nix's `frappe-worker-<queue>`, `frappe-db-password`).
-   **Adopted:** frappe-nix#151; odoo-nix#73 (`init`, `migrate`, `web` and `db`).
-   **Status:** decided.
-   **Check:** the base's `lib-nixos` evaluates the fields in a stub product, and frappe-nix's `tests/logging-fields.nix` and odoo-nix's `tests/module-eval.nix` assert them against `lib.journald.roles`.

### Journald line format

-   **Convention:** `<N>{logger} [{site or db}] msg`, from `JournaldFormatter(logger=None, tenant=None)` in the core (python/journald.py). `<N>` is the record's syslog priority by threshold (critical 2, error 3, warning 4, info 6, below 7), on every line of the record, tracebacks included; ANSI escapes are stripped; there is no timestamp, pid or level name, which journald records itself. The product says who the tenant is (`tenant(record)`: Frappe's `frappe.local.site`, Odoo's `record.dbname`), may fix the logger name (Frappe prints the module, not `<module>-<site>`), and may append what its framework puts after a message by overriding `message()` (Odoo's `perf_info`). Its patching into the framework's logging stays its own.
-   **Adopted:** frappe-nix#151 and odoo-nix#73 (`OdooFormatter`, on the core's `JournaldFormatter`).
-   **Status:** decided.
-   **Check:** the base's `lib-journald`, on every preset interpreter.

## Containers

### Images

-   **Convention:**
    -   images are `[<registry>/]<name>/<role>`, and flake outputs are `container-<role>`;
    -   every image carries OCI labels: `org.opencontainers.image.title`, `source`, `version`, `licenses`, and `revision` where the product knows it;
    -   every image that serves HTTP has a healthcheck;
    -   with `containers.nonRoot`, an image runs as the product's user, uid and gid 1000, with its own `/etc/passwd` and `/etc/group`. `containers.nonRoot` was off through 1.x, because a volume a root image wrote needs a one-time `chown` first, and is on by default since each product's 2.0.0 (odoo-nix#99, frappe-nix#212);
    -   an nginx image keeps port 80. Run as non-root under rootless Podman, it needs `--sysctl net.ipv4.ip_unprivileged_port_start=0`.

    A product builds these pieces with `lib.containers.mk { pkgs, label, name, user, home, nonRoot, source, version, licenses, … }`: `imageName <role>`, `labels <role>` (with `revision` when it is not null, and `labelOverrides` over them), `user` and `homeEnv`, `users` (the `/etc/passwd` and `/etc/group`, in every image), `healthcheck <command>` (every 30 seconds, 10 seconds to answer, 3 retries, and no failure counted in the first 120 seconds), and `fakeRootCommands { writable ? [ ], dirs ? [ ] }`, which makes `/tmp` world-writable, creates the directories, and with `nonRoot` gives the user the `writable` ones. The probe a healthcheck runs stays the product's, since it asks the product's own readiness endpoint.
-   **Adopted:**
    -   frappe-nix#157: `[<registry>/]<name>/<role>` and `container-<role>`. The old output names and `frappe-nix.containers.aliases` were kept through 1.x, and 2.0.0 removed them (frappe-nix#212). The runtime, web, socketio and nginx images have a healthcheck; scheduler, the workers and bench do not. With `containers.nonRoot`, the default since 2.0.0 (frappe-nix#212), the images run as `frappe`. frappe-nix#211 builds them with `lib.containers`.
    -   odoo-nix#81: the output is `container-odoo`, and the image `[<registry>/]<name>/odoo` since 2.0.0 (1.x named it `<name>-odoo`). With `containers.nonRoot`, the default since 2.0.0, it runs as `odoo`, home `/var/lib/odoo`. `containers.labels` overrides the labels. odoo-nix#118 builds it with `lib.containers`.
-   **Status:** decided.
-   **Check:** the base's `lib-containers` evaluates a stub product's images built from `lib.containers`: their names, labels, user and healthcheck, with and without `nonRoot`. It holds both products' own passwd and group derivations and frappe-nix's `fakeRootCommands` as golden values, so adopting `lib.containers` changes nothing in frappe-nix's images. odoo-nix's `fakeRootCommands` text differs (`chown -Rh` for `chown -R`, and the directories listed), so adopting it changes that text but not the image's layers. Each product evaluates its image configs (odoo-nix's `container-user`). Both build their images with `lib.containers`: frappe-nix#211, whose images' derivations are unchanged, and odoo-nix#118, whose image layers are byte for byte the same.

## Repository

### Formatter

-   **Convention:** nixfmt-rs, through `nix fmt` and the nix-lint check (nixfmt, statix, deadnix), pinned by this repository's `lib.checks.nixLint`. The check also compares `statix.toml` with this repository's copy ([Repository files](#repository-files)). Each product registers it over its whole tree, leaving out what is not its own Nix:

    ```nix
    nix-lint = devops-nix.lib.checks.nixLint {
      inherit pkgs;
      src = ./.;
      product = "odoo-nix";
      ignore = [ "tests/fixtures" "templates" ];
    };
    ```
-   **Adopted:** both. odoo-nix's switch from nixfmt was one formatting commit, listed in `.git-blame-ignore-revs` with odoo-nix#76's prek sweep.
-   **Status:** decided.
-   **Check:** the nix-lint check (`lib-nix-lint` in the base).

### CI

-   **Convention:** an action is pinned by the rule for its kind of `uses:`, and a floating branch ref is never allowed:
    -   **A workflow step's action**, which gh-actions-lock can pin: an exact release tag (`vX.Y.Z`). The repository needs its lock file, `.github/workflows/actions.lock`, for a tag. A full commit SHA with the version in a trailing comment is accepted there too, which is how the products and this repository pin today.
    -   **A reusable workflow call** (`uses: owner/repo/.github/workflows/x.yml@ref`): a full commit SHA with the version in a trailing comment, because gh-actions-lock does not cover reusable workflows. A reusable workflow of an Avunu repository may instead name its exact release tag (`@vX.Y.Z`); the lock does not cover that either, so the tag stays a name rather than a commit. Any other owner's reusable workflow keeps the SHA.
    -   **A composite action's steps** (`.github/actions/*/action.yml`) that call remote actions: a full commit SHA with the version in a trailing comment, because gh-actions-lock refuses to lock them without `--ignore-local-actions`.
    -   **A floating branch ref** is never allowed, in any of these places.

    A local `./` path is not pinned, and a `docker://` image is pinned by its sha256 digest. A `lint` job runs prek over the whole tree. A `flake` job runs `nix flake check` and builds the checks; VM tests may run in a job of their own. The docs are checked by `Avunu/site-docs`'s `check-docs.yml` ([Docs pipeline](#docs-pipeline)). Dependabot pull requests auto-merge, and are kept up to date with the default branch. Dependabot auto-merge and update-branches now live in `avunu/gitops` (v1.0.0), and a repository that adopts them takes them from there. This repository's own reusable workflows, `dependabot-auto-merge.yml` and `dependabot-update-branches.yml`, stay for their existing callers and get no new callers; the example below is one of those callers. The pin is a release's commit, with its version in the comment ([Releases](releases.md#following-a-release)). Dependabot's github-actions entry moves it:

    ```yaml
    on:
      pull_request:
      push:
        branches: [main]
      schedule:
        - cron: "0 9 * * *"
      workflow_dispatch:

    permissions: {}

    jobs:
      auto-merge:
        if: github.event_name == 'pull_request' && github.event.pull_request.user.login == 'dependabot[bot]'
        permissions:
          contents: write # gh pr merge --auto
          pull-requests: write # gh pr merge --auto
        uses: Avunu/devops-nix/.github/workflows/dependabot-auto-merge.yml@<sha> # vX.Y.Z
        secrets:
          APP_ID: ${{ vars.AVUNU_CI_APP_ID || secrets.AVUNU_CI_APP_ID }}
          APP_PRIVATE_KEY: ${{ secrets.AVUNU_CI_PRIVATE_KEY }}

      update-branches:
        if: github.event_name != 'pull_request'
        permissions:
          contents: write # update-branch
          pull-requests: write # update-branch
          actions: write # dispatch the required checks without the App
        uses: Avunu/devops-nix/.github/workflows/dependabot-update-branches.yml@<sha> # vX.Y.Z
        with:
          dispatch: check.yml
        secrets:
          APP_ID: ${{ vars.AVUNU_CI_APP_ID }}
          APP_PRIVATE_KEY: ${{ secrets.AVUNU_CI_PRIVATE_KEY }}
    ```

    `dependabot-auto-merge.yml`'s inputs carry the policy. `update-types` (default `major minor patch other`, where `other` is an update with no semver type, such as a flake input) lists what auto-merges; `exclude-ecosystems` (default none) lists ecosystems a person reviews; `review-dependencies` (default none) lists dependencies, by fetch-metadata's names, whose pull requests a person reviews, alone or in a group; `merge-method` (default `squash`) is passed to `gh pr merge`. Two jobs without the key must both allow the merge before the `auto-merge` job that holds it runs: `policy` decides from fetch-metadata, and `diff` reads the pull request's diff (base to the run's head) with only `gh`, so a bumped fetch-metadata cannot wave a pull request through. `diff` holds one that changes a `<name>@` reference to a `review-dependencies` name and, with `github_actions` in `exclude-ecosystems`, one that changes a workflow or an action file. `auto-merge` passes `--match-head-commit` with the head both read; GitHub checks it when auto-merge is enabled, not at the merge, and leaves auto-merge on when the pull request moves, so when either job holds a head, `hold` turns off auto-merge an earlier head's run enabled, with `GITHUB_TOKEN`. This repository excludes `github_actions`, which is what holds every action bump: it calls its own copy of the workflow at the pull request's head, whose `auto-merge` job would otherwise hand the App's key to a bumped action before review, and its composite actions and pins run in the products' key jobs. Its `review-dependencies` is a partial backstop that names the actions such jobs are known to run (create-github-app-token here; checkout, download-artifact, upload-artifact, setup-uv, fetch-metadata, release-please-action, nix-installer-action, magic-nix-cache-action and cachix-action in the products' key jobs); it goes stale when a key job adds an action, the ecosystem rule does not. Every Dependabot pull request auto-merges by default, github-actions bumps included: their required checks run the bumped actions before the merge, and a pull request whose checks fail stays open. frappe-nix, odoo-nix and wordpress-nix take the defaults; wordpress-nix's gate is its `flake` and `smoke` checks (`ci / flake`, `ci / smoke`), which its default branch must require before auto-merge waits on anything. The workflow decides by ecosystem and update type, not by group, so a group a person reviews is the caller's `if`. odoo-nix's OCB pins (`dependabot/nix/ocb-*`), which can need a relock, auto-merge like the rest since odoo-nix#128: its `main` requires `flake`, so a red one waits for the relock. A repository that wants majors reviewed passes `update-types: minor patch other`.

    `dependabot-update-branches.yml` runs on each push to the default branch and daily, and brings every open Dependabot pull request that is behind it up to date through the update-branch API, which merges the base in. It does not comment `@dependabot rebase`: Dependabot answers that from a GitHub App or github-actions[bot] with "only users with push access can use that command". Once its branch is updated, Dependabot stops rebasing the pull request, so a later conflict needs a person; auto-merge usually lands it first. One that is not behind, one with a conflict and one Dependabot did not open are left alone. Its `dispatch` input lists the workflows whose checks the default branch requires.

    Both take the org's GitHub App as two secrets, `APP_ID` and `APP_PRIVATE_KEY`, and enable auto-merge, comment and update with its token. A merge GitHub makes for the App raises a `push`, so CI and release-please run on the default branch at once, and a branch the App updates starts its checks. Without the App, `GITHUB_TOKEN`: its merge raises no `push` (the release workflow's daily cron catches up), and `dispatch`'s workflows are dispatched on each branch it updates. A run Dependabot starts sees only Dependabot secrets, so the App's ID is a Dependabot secret as well as an Actions variable. Every job that holds `APP_PRIVATE_KEY` or mints the App's token runs on GitHub-hosted `ubuntu-latest`, hard-coded, whatever runners the caller uses, and checks nothing out: the App writes to every repository it is installed on, and a shared self-hosted runner keeps state from earlier jobs (any repository's, a dependency's, a fork's) that could read the key. `dependabot-auto-merge.yml` runs `dependabot/fetch-metadata` in a `policy` job of its own, with read-only permissions and no key, and mints the token only in the `auto-merge` job that needs it.

    **Auto-merge is only as safe as the checks marked required on the default branch**, so `flake` is a required check. Without it, auto-merge merges a bump before its checks fail.

    **Fixes are pushed, not only reported.** An `autofix` workflow runs `nix fmt` and the prek hooks over each pull request from a branch of the repository, through this repository's `pre-commit-autofix` action, and pushes what they rewrite as a `style:` commit, so a contributor without `prek install` gets a passing `lint` without a second round trip. `lint` stays the gate. A push made with `GITHUB_TOKEN` starts no workflow, so the action dispatches the workflows whose checks the default branch requires on the branch, as each product's release workflow does for the release pull request. That is also why it cannot loop. A fork's branch is not the token's to push to, so a fork's pull request gets the lint job's diff instead:

    ```yaml
    on: pull_request

    permissions: {}

    jobs:
      autofix:
        if: github.event.pull_request.head.repo.full_name == github.repository
        permissions:
          contents: write # the push
          actions: write # gh workflow run
          pull-requests: write # the comment
        steps:
          - uses: actions/checkout@<sha> # v7
            with:
              ref: ${{ github.event.pull_request.head.sha }}
              persist-credentials: true # zizmor: ignore[artipacked] the action pushes
          - uses: Avunu/devops-nix/.github/actions/pre-commit-autofix@<sha> # main (no release yet)
            with:
              fixers: nix fmt
              dispatch: |
                check.yml
                pr-policy.yml
    ```

    **Failures are reported on the pull request.** A job that builds Nix tees its log, and on failure the `nix-failures` action turns it into the failed derivations and the end of each one's log, uploaded as a `failures-<job>` artifact. A last `report` job runs the `check-report` action, which comments the jobs' results and those details on the pull request when a job failed, and edits that comment once they pass, so a green pull request gets no comment and a red one that went green does not keep a stale one. A test runner that measures coverage comments its coverage and failed tests the same way, through the `sticky-comment` action.
-   **Adopted:**
    -   frappe-nix: SHA pins and the `lint`, `flake` and `vm-tests` jobs; the reusable workflow since frappe-nix#159. Its `main` requires the docs check (`build / Check`) and `flake`; `flake` became required on 2026-10-22, after frappe-nix#163 merged with it failing.
    -   odoo-nix: SHA pins, the `lint` job (odoo-nix#76), and `flake`, which builds every check; the reusable workflow since odoo-nix#78. Its `main` requires `flake` and `pr-policy`, since odoo-nix#63 merged red.
    -   This repository: every nix, pre-commit and uv Dependabot pull request auto-merges with the org's GitHub App, a github-actions one waits for a person, and `dependabot-update-branches.yml` keeps them all up to date. The products take both, pinned to the revision that has them: frappe-nix#234, odoo-nix#128 and wordpress-nix#77.
    -   Both, and this repository: `autofix` and the `report` job. frappe-nix's `app-test` comments its `frappe-test` report (coverage, stage verdicts and failed tests) on the app's pull request. odoo-nix measures no coverage yet, so its report is the failures alone.
-   **Status:** partial: frappe-nix's required checks, and the products' move to `dependabot-update-branches.yml` and the App.
-   **Check:** `ci-pins` (`lib.checks.ciPins`, through [`lib.checks.conventions`](#tests)): every `uses:` in `.github/workflows` and `.github/actions` is pinned by a 40-character SHA with a trailing comment, or a `docker://` image by its sha256 digest, except a local `./` path; where `.github/workflows/actions.lock` exists, a workflow step's exact release tag passes too. It checks that the lock file exists, not what it locks: `gh actions-lock --verify` does that. It cannot tell a version from any other comment. The base runs it on itself. Required checks are repository settings, which no check in the tree can see.

### Repository files

-   **Convention:** the same set in both: `.editorconfig`, `.envrc`, `.pre-commit-config.yaml`, `committed.toml`, `ruff.toml`, `ty.toml` and `statix.toml`, and `version.txt` once releases are wired up. Each product keeps its own copy at its root, because the tools read them from there, and the shared settings in each match this repository's copy.

    The rule is the same for every shared file: **the product's copy makes every setting this repository's copy makes, with the same value, and may add its own.** Not byte-identical copies, because the products legitimately add to them: frappe-nix's `ruff.toml` extends Frappe's own ruff config, and both products' prek configurations add hooks and exclude their own paths. A list is one value and is compared whole, except `committed.toml`'s scope list ([Commits](#commits)). Per file, a setting is:

    | File | A setting is | Not compared |
    | --- | --- | --- |
    | `statix.toml`, `ruff.toml` | each key, by its path through the TOML tables | — |
    | `committed.toml` | each key, as in `ruff.toml`; and each scope in `allowed_scopes`, which the product's list must have, in any order, beside its own | — |
    | `.editorconfig` | each key under a section (`[*.py] indent_style`), and the preamble's `root` | — |
    | `.pre-commit-config.yaml` | each hook, by repository URL and hook `id` (with its `name` where the base gives one), and each key the base sets on it (`args`) | `rev`, which each repository's Dependabot moves on its own schedule; the top-level `exclude` and other keys, which name the repository's own paths |

    Where a product has to set a shared setting differently, it lists the setting as an exception in its check and says why in a comment next to it: frappe-nix's Python is written in Frappe's style, so its `[*.py] indent_style` is `tab`. An exception for a setting this repository no longer makes fails the check, so exceptions do not outlive their reason.

    ruff's `extend` was the obvious alternative for `ruff.toml`, and it was rejected: it takes a path, and this repository's copy is in the Nix store, which an editor or a prek run outside the development shell does not have. The base's ruff settings are few (the `target-version` floor), so copying them in is cheaper than any mechanism that resolves a store path.
-   **Adopted:** frappe-nix has every file, with the `[*.py] indent_style` exception. odoo-nix has every file since odoo-nix#76 (`.envrc`, `ty.toml`), with no exceptions. Both have `version.txt`. Both `committed.toml` files carry the shared scope list (odoo-nix#114, frappe-nix#206; [Commits](#commits)).
-   **Status:** decided.
-   **Check:** `lib.checks.nixLint` compares `statix.toml`, and `lib.checks.sharedConfig` the rest:

    ```nix
    shared-config = devops-nix.lib.checks.sharedConfig {
      inherit pkgs;
      src = ./.;
      product = "frappe-nix";
      # Python here is Frappe's style: tabs, as Frappe's own .editorconfig.
      exceptions.".editorconfig" = [ [ "*.py" "indent_style" ] ];
    };
    ```

    `files` defaults to `.editorconfig`, `.pre-commit-config.yaml`, `committed.toml` and `ruff.toml`; a product that has no Python yet can drop `ruff.toml` from it until it does.

### Dependabot

-   **Convention:** one shape: commit prefix `fix(deps)`, so a merged bump cuts a patch release through release-please; a seven-day cooldown (`cooldown.default-days: 7`); and one group per ecosystem (`patterns: ["*"]`), plus named groups only where inputs must move apart (odoo-nix's `ocb` and `odoo-ls`). A bump to development-only tooling that ships nothing keeps `chore(deps)`. Each product lists its own ecosystems. Every pull request, github-actions bumps included, auto-merges once the required checks pass and is kept up to date with the default branch, through the reusable workflows in [CI](#ci).
-   **Adopted:**
    -   frappe-nix#159: nix, pre-commit and github-actions with `fix(deps)`, and uv in `/dev` (its own lint and type-check tools, the `dev-tools` group) with `chore(deps)`. Every ecosystem has the cooldown.
    -   odoo-nix#78: nix (with the `ocb` and `odoo-ls` groups), pre-commit and github-actions, all `fix(deps)`, all with the cooldown. It has no uv entry, because its template's lock cannot be resolved without a project.
    -   This repository, which releases from v1.0.0 ([Releases](releases.md)): github-actions over `.github/workflows` and `.github/actions` with `fix(deps)`, because the composite actions and the reusable workflow run some of those pins in the products (a bump of a pin only its own CI runs cuts a patch release too); nix and pre-commit with `chore(deps)`, because both products `follows` its nixpkgs and flake-parts and compare `.pre-commit-config.yaml` without `rev`, so those bumps ship nothing; and uv over `/standards`, standards-core's own project, with `fix(deps)`, because the products install standards-core from it, so its dependencies ship.
-   **Status:** decided.
-   **Check:** `dependabot` (`lib.checks.dependabot`, through [`lib.checks.conventions`](#tests)): every ecosystem in `.github/dependabot.yml` has the prefix, the cooldown and a `patterns: ["*"]` group. A product lists its development-only entries, which take `chore(deps)`:

    ```nix
    dependabot.development = [ { ecosystem = "uv"; directory = "/dev"; } ];
    ```

    An entry listed there that the file does not have fails the check. The base runs it on itself with the default prefixes, listing its flake inputs (`nix`) and prek hook revs (`pre-commit`) as development tooling.

### Docs pipeline

-   **Convention:** `Avunu/site-docs`'s `check-docs.yml`, and frappe-nix's page structure: getting started, scaffolding, development, production, reference.
-   **Adopted:** frappe-nix always. odoo-nix#79 dropped `docs-site/` and `docs-publish.yml` and split its README into those pages.
-   **Status:** decided.
-   **Check:** not yet in the base; the workflow each product calls is visible in its `.github/workflows`.

### Tests

-   **Convention:** every check and VM test a product defines is a `checks.<system>.<x>` attribute, registered through one helper, `lib.checks.mk`. The naming scheme:

    -   `<x>` is kebab-case and names what is checked (`agecheck`, `db-nocow`, `migrate-rollback`), never the kind of check: no `eval-`, `module-` or `vm-` prefix, because the helper already records the kind.
    -   A check that runs once per framework series takes the series' major version as a suffix: `<x>-<major>` (`devguard-18`, `devguard-19`).
    -   The derivation is named `<product>-<x>-check` (`frappe-nix-agecheck-check`), so a build log names the product and the check. VM tests keep nixpkgs' prefix: `vm-test-run-<product>-<x>`.
    -   The test's own files sit beside the code (`tests/<x>.sh`, `tests/<x>.nix`, `tests/test_<x>.py`), named by the same `<x>`.

    `lib.checks.mk { pkgs, product }` returns:

    | Function | Use |
    | --- | --- |
    | `script <x> { src ? null, tools ? [ ], env ? { }, drvArgs ? { } } <text>` | A shell script, run with `tools` on PATH, in a writable copy of `src` if given, with a writable `HOME` and pipefail on. It passes when it exits 0. It may write a report to `$out`, a file or a directory. |
    | `eval <x> { assertion, message }` or `eval <x> { expected, actual, message ? "" }` | A Nix expression, judged at evaluation and reported at build, so a failure fails one named check, not the whole evaluation. The failure prints the message and, for `expected`/`actual`, a diff of their JSON. |
    | `nixosTest <x> <module>` | A NixOS VM test (`pkgs.testers.runNixOSTest`), named by the helper; the module sets no `name`. |
    | `checkName <x>` | The derivation name, `<product>-<x>-check`, for a check built some other way. |

    `lib.checks.nixLint` and `lib.checks.sharedConfig` are built with it and take the same `product`.

    `lib.checks.conventions` returns the checks that confirm a product follows this page, by check name, for the product to merge into its checks. It reads the names of the checks it is merged into, so it can pass them back in:

    ```nix
    checks = forAllSystems (
      pkgs:
      {
        # ... the product's own checks
      }
      // devops-nix.lib.checks.conventions {
        inherit pkgs;
        src = ./.;
        product = "frappe-nix";
        checks = self.checks.${pkgs.stdenv.hostPlatform.system};
        dependabot.development = [ { ecosystem = "uv"; directory = "/dev"; } ];
        options = {
          # The perSystem options, from a flake built with the product's
          # flakeModule and `debug = true`: .allSystems.${system}.options.
          shell = benchFlake.allSystems.${pkgs.stdenv.hostPlatform.system}.options;
          # The NixOS options, from nixos/lib/eval-config.nix with nixosModules.default.
          nixos = nixosEval.options;
        };
        tenant = { shell = "defaultSite"; nixos = "sites"; };
        settings = [ { module = "nixos"; path = [ "sites" "<name>" "settings" ]; format = "json"; } ];
        # Each command's words; the check runs them with --help. benchCli is
        # frappe-nix-bench (lib/bench-cli.nix), the command bench restore runs.
        commands = {
          restore = [ benchCli "restore" ];
          scaffolder = lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.frappe-init;
        };
        envVars.exceptions = [ "FRAPPE_SERVE_ASSETS" "FRAPPE_WEB_THREADS" ];
      }
    );
    ```

    It returns `ci-pins` ([CI](#ci)), `dependabot` ([Dependabot](#dependabot)), `check-names`, `env-vars` ([Tool-owned variables](#tool-owned-variables)), `option-paths`, `config-blocks` and `command-flags`. `check-names` fails on a name that is not kebab-case or has a kind prefix. `option-paths` finds the options of [Restore](#restore), [devguard](#devguard), [the development shell option tree](#the-development-shell-option-tree), [NixOS module path](#nixos-module-path) and [Identity options](#identity-options) under `<p>-nix.*` in `options.shell` and `services.<p>-nix.*` in `options.nixos`; `config-blocks` checks the [Framework config blocks](#framework-config-blocks) in `settings`. Both read the options and build nothing, and come only with `options`, which needs `tenant` and `settings` too. A path writes an attribute set's names and a list's items as the manual does: `<name>` (or the type's own placeholder, such as `<fqdn>`) and `*`. An alias does not count as the option, visible or not. `command-flags` runs each of `commands`, `restore` and `scaffolder`, with `--help` in the build sandbox, and finds the flags [Restore](#restore) and the [Scaffolder](#scaffolder) name at the head of its option lines; it comes only with `commands`. Two spaces or a tab end a line's flags, and a metavar is in upper case or in brackets (`--at TEXT`, `--at <when>`, `--files FILES [FILES ...]`). It reads `--files / --no-files`, `--files/--no-files` and `--[no-]files` as both flags. A help in another shape fails the check, and never passes it wrongly. The sandbox has no dev shell, so a command prints its help before it reads its configuration or environment. frappe-nix's restore does since frappe-nix#213. `checkNames.exceptions`, `optionPaths.exceptions`, `envVars.exceptions` and `commandFlags.exceptions` list the names, option paths, variables and flags (`"restore --no-force"`) allowed to break the rule; one that no longer does fails the check. A product that is not ready for one check yet leaves it out with `removeAttrs`, as it might `env-vars` until its names are sorted. Each check is also exported on its own (`lib.checks.ciPins`, `lib.checks.dependabot`, `lib.checks.checkNames`, `lib.checks.envVars`, `lib.checks.optionPaths`, `lib.checks.configBlocks`, `lib.checks.commandFlags`).
-   **Adopted:** odoo-nix#77 and frappe-nix#160 register every check through `lib.checks.mk` (odoo-nix's `module-nginx` became `nginx`). Every frappe-nix derivation is `frappe-nix-<x>-check` or `vm-test-run-frappe-nix-<x>`, except `runtime`, which is the `frappe-runtime` package itself. odoo-nix registers `lib.checks.conventions`, with all seven checks, `option-paths` and `config-blocks` on Linux only (odoo-nix#122). frappe-nix registers it the same way (frappe-nix#213).
-   **Status:** decided.
-   **Check:** the base's `lib-mk` tests the helper, and `check-names` (`lib.checks.checkNames`, through `lib.checks.conventions`) the names. The base runs `check-names` on itself, and `lib-conventions` tests the entry point and its checks against a stub product.

### Commits

-   **Convention:** conventional commits, enforced by `committed` in a required `pr-policy` job, with one scope list for both products. A breaking change is a deliberate `Release-As: N.0.0` footer, never `!` or `BREAKING CHANGE`, which the policy refuses; `deprecate` is a commit type of its own.

    The rules live in this repository's `committed.toml`, and each product keeps a copy at its root, where `committed` reads it ([Repository files](#repository-files)). Its scope list is every scope either product has used, and the ones this repository's commits use, so a scope one repository coins is not refused in the other. A product's list has every shared scope and may add scopes of its own, which need no exception; a scope both products use belongs here. The commit types and the other rules are compared whole: a product cannot add a type, because the types decide releases.

    This repository releases with release-please from v1.0.0 ([Releases](releases.md)) and has no `pr-policy` job. Its commits use the same types and scopes, and mark a breaking change with `!` and a `BREAKING CHANGE` footer.
-   **Adopted:** both enforce it with `committed.toml` and `pr-policy`. The shared list is frappe-nix's 61 scopes, the union of both products' history (frappe-nix#159), with `conventions`, `sources` and `tui` from this repository. Both products carry it: odoo-nix since odoo-nix#114, which took the whole list in place of its 30, and frappe-nix since frappe-nix#206, which added this repository's three (#33).
-   **Status:** decided.
-   **Check:** `lib.checks.sharedConfig` compares each product's `committed.toml` with this repository's copy. Each product's `pr-policy` job runs `committed` over its pull requests.

## Standards

The app standards tools: what a product's `<cli>` (`frappe-nix`, `odoo-nix`) does over the repositories built on it, from managed files to CI and the fleet. standards-core (`standards/`, [Library: Standards](library.md#standards)) is their shared engine, and its design contract is [standards/DESIGN.md](https://github.com/Avunu/devops-nix/blob/main/standards/DESIGN.md). Below, `<P>` is the product's `Identity.env_prefix`, which the [tool-owned variables](#tool-owned-variables) rule makes `FRAPPE_NIX` and `ODOO_NIX`.

### Exit codes

-   **Convention:** one table for every `<cli>` command, the highest code that applies winning: 0 clean; 1 drift (`sync --check`), or a policy, guard or repository that failed (`policy`, `ci fast-forward`, `repo apply`, `repo audit` amber or red); 2 an invalid configuration or argument, a checkout that has not opted in, or no command; 3 the environment: not a checkout, not git, an unreadable lock, a fetch or narHash failure, version skew, a `requires-<product>` range that excludes the tools, or a bug. A failure no command anticipated is `<cli> <command>: internal error: <Type>: <message>` and exit 3, never 1, which means drift; `<P>_DEBUG=1` prints its traceback. A command's own failure is one line, `<cli> <command>: <message>`.
-   **Adopted:** frappe-nix's tools (its app standards' table); standards-core (DESIGN §6.1, §6.2), which odoo-nix's tools build on and frappe-nix's will.
-   **Status:** partial: frappe-nix moves onto standards-core in a later phase, with this table unchanged.
-   **Check:** standards-core's suite (`lib-standards`), and each product's conformance check (`lib.standards.conformance`).

### Sync flags

-   **Convention:** `<cli> sync --write|--check` renders, writes or checks the managed files of the checkout in the current directory, and the scaffolder's `--sync` and `--check` run it. The core flags are `--standards <profile>` (opt in: create the `[tool.<table>]` table), `--profile-path <dir>`, `--force` (replace an unmanaged file on first opt-in), `--dry-run`, `--skip-lock`, `--offline` (also `<P>_OFFLINE=1`), `--only <path>[,…]`, `--format text|json|github` and `--expect-rev <rev>`, in that order. A product's own flags go at the slots it names among them (frappe-nix: `--init-listing` after `--only`). `--check` runs no `nix`, `uv` or `npm`, so a no-Nix CI job runs it. The JSON report is `{"status", "<report key>": {"rev", "version"}, "files", "profile", "modules"}`, in that order.
-   **Adopted:** frappe-nix's tools; standards-core (DESIGN §6.2-§6.4).
-   **Status:** partial, as above.
-   **Check:** standards-core's suite; the frappe parity harness (`parity/frappe/check.py`) compares `--help` and the reports with frappe-nix-tools' own.

### Variables the standards tools read

-   **Convention:** every variable standards-core reads or sets is `<P>_<X>`:

    | Variable | Meaning |
    | --- | --- |
    | `<P>_OFFLINE=1` | `sync --write` runs no `nix`, `uv` or `npm` command, and reports the locks it would make |
    | `<P>_ALLOW_SKEW=1` | no version-skew rows: a self-test, `repo audit --against latest`, the drift step |
    | `<P>_EXPECT_REV` | the engine revision the tools were installed from (`standards-install` exports it; a workflow passes it as `sync --check --expect-rev`) |
    | `<P>_FETCH_TOKEN` | a token for private profile and pin repositories, sent over https only and dropped on a redirect |
    | `<P>_PIN_URL` | a tarball URL template for `pin-path` (mirrors, tests) |
    | `<P>_ISSUE_TOKEN` | the token `repo audit --issue` writes the scorecard issues with |
    | `<P>_URL_OVERRIDE` | an engine's self-test only: lock the checkout under test in the engine's place (with `<P>_ALLOW_SKEW=1`) |
    | `<P>_DEBUG=1` | print the traceback of an internal error |
    | `<P>_SYNC_RESULT`, `<P>_SYNC_REEXEC`, `<P>_SYNC_REENTERED`, `<P>_SYNC_LOCK_CHANGED`, `<P>_LOCKED_REV`, `<P>_CI` | sync's own hand-over between its phases (the re-exec from the locked engine and the re-entry into the dev shell); never set by hand |

    The core reads no other variable of the product's, except the GitHub runner's own (`GITHUB_OUTPUT`, `GITHUB_REPOSITORY`, the pull request's event values the policy step passes) and `GH_TOKEN` for `gh`.
-   **Adopted:** frappe-nix's tools read the `FRAPPE_NIX_*` names; standards-core reads them for any product.
-   **Status:** partial, as above.
-   **Check:** each product's conformance check refuses a variable with one of these suffixes under another prefix in its data, and `env-vars` ([tool-owned variables](#tool-owned-variables)) covers the product's own code.

### Relock push

-   **Convention:** a relock is planned in a job that holds no write token, which runs the pull request's code, and pushed by a job that may hold the org App's key, which runs none of it. The push job treats the plan's patch as data. `<cli> ci apply-relock-patch --patch <file>` refuses a rename, copy or mode change from the patch text, applies it to the index, and refuses any entry that is not an added, modified or deleted regular file (mode `100644`) at a path the product names (`ci.relock_patch_paths`, globs), a symlink, a path under `.github/`, or an empty patch. `<cli> ci verify-relock --base <sha> --head <tree>` then asks the product (`ci.verify_relock`) what the relocked files say against a commit the integration branch holds: `ok`, `needs-review` (pushed with auto-merge off) or `reject` (exit 1, nothing pushed), in the `decision` output. The rule a product applies is "the URL names the same package and version", never a vendor host allowlist.
-   **Adopted:** frappe-nix's tools have `verify-relock` (its `lockcheck`) and the patch check as a shell step in `app-deps.yml`; odoo-nix has the shell step in `odoo-deps.yml`. standards-core has both steps (DESIGN §8.1); wordpress-nix is to use them, with `nix/vendor-hash` as its one path and a `composer.lock` check.
-   **Status:** partial: the products' shell steps move to `apply-relock-patch` when each next touches its deps workflow.
-   **Check:** standards-core's suite (`test_relock`).

### Deployment projects

-   **Convention:** a product whose targets include deployment projects (a WordPress site, deployed by the cluster rather than released) ships a `deployment@<minor>` built-in profile beside `recommended@<minor>`, and plain `deployment` means its newest snapshot. A deployment project has no release flow: no release tool (release-please), no tags and no release branch, so the profile keeps `releases` off and resolution refuses a checkout on it that turns `releases` on. Its other modules (commits, dependabot, ci, repo-policy) are as `recommended`'s.
-   **Adopted:** standards-core (DESIGN §4.4); wordpress-nix's site repositories are to be the first, with their required checks `ci / flake`, `ci / smoke` and `ci / audit`.
-   **Status:** partial: no product ships a `deployment@*` snapshot yet.
-   **Check:** each product's conformance check refuses a `deployment@*` that turns `releases` on.

### Composite actions and pins

-   **Convention:** a product's standards CI jobs call the `standards-*` composite actions of this repository (install, pr-policy, release-ff, deps-automerge, update-branches, fleet-audit), pinned by SHA like any action. The job graph stays in the product. The actions' `@<sha>`, the flake input `devops-nix` and the tools' `standards-core @ git+https://github.com/<owner>/devops-nix@<sha>#subdirectory=standards` dependency name one commit, which is on `main` or a `v*` tag.
-   **Adopted:** odoo-nix with its tools' move onto standards-core; frappe-nix in a later phase.
-   **Status:** partial.
-   **Check:** `standards-core-pins` (`lib.standards.pins`) in the product's checks, and `python -m standards_core.testing.pins --reachable …` in its CI.

## The development shell option tree

**Status:** _partial_ (adopted as proposed on 2026-10-17): odoo-nix's `mailpit.pop3.*` and `devguard.mail.{sender,unmute}` ([odoo-nix#120](https://github.com/Avunu/odoo-nix/issues/120)). **Adopted:** frappe-nix#124 and odoo-nix#58.

Both devenv modules had a `devguard` tree. odoo-nix also had a `dev` tree, which held one option, `dev.autoReload`. Since the whole module configures the development shell, `dev` named nothing, and the options related to it were spread elsewhere in both products (odoo-nix: `odooConf.devMode`, `odooConf.workers`, `testBrowser`, `ide`; frappe-nix: `runtime.dev`, `watch.*`, `assets.reassert.*`). `devguard` names a real subsystem and stays, but held the Mailpit catcher's settings, which are not a guard. Ports were spread over four trees in odoo-nix.

For both products:

| Tree | Holds | Moved in |
| --- | --- | --- |
| `watch` | What the shell does when a file changes. `watch.python` (bool, default true): restart the server on a Python change. frappe-nix keeps `watch.{apps,excludePublishers,rtl,nativeSass}` and has `watch.reassert`. | odoo-nix `dev.autoReload` and frappe-nix `runtime.dev` became `watch.python`; frappe-nix `assets.reassert` became `watch.reassert`. odoo-nix keeps its assertions that `watch.python` needs `workers = 0` and a reloading `devMode`. The `dev` tree is removed. |
| `devguard` | Guard policy only: what is refused or redirected. Shared guards `egress`, `mail`, `jobs`, `backups`, `objectstore` and `webhooks`, each with `enable` and the same shape. Product guards beside them (frappe-nix `integrations`, `google`, `plaid`; odoo-nix `iap`). | `scheduler` and `crons` became `jobs`. `devguard.mail` keeps `enable`, `sender` and `unmute`. |
| `mailpit` | The catcher as a service: `mailpit.{enable,host,port,httpPort}` and `mailpit.pop3.{enable,port,user,password}`, with ports defaulting from `ports`. On by default in both products, whether or not the mail guard is on. | `devguard.mail.{host,smtpPort/port,httpPort}` from both, and frappe-nix's `devguard.mail.pop3.*`. |
| `ports` | `ports.{base,offset,worktreeSalt}` and one derived attribute per service port (`ports.http`, `ports.smtp`, `ports.mailUi`, `ports.db`, …) that the rest of the module reads, all from `lib.ports.options`. Each can still be forced with `lib.mkForce`, which is why they are not `readOnly`: a read-only option refuses that override too. A product that leases its ports at run time (see [Ports](#ports)) adds `ports.strict` (refuse a taken preferred port rather than move past it; null for the product's default) and `ports.span` (how many ports past the preferred one to try) beside them; frappe-nix declares both itself, outside `lib.ports.options`, and odoo-nix takes the same names if it leases. | odoo-nix `odooConf.httpPort`, `odooConf.geventPort` and `odooConf.dbPort`, and the Mailpit ports. |

This keeps the decided name `port`: the SMTP port is `mailpit.port`, which defaults to `ports.smtp`, and the mail guard redirects to it. Mailpit starts before the server from the `mailpit` tree, so a server with the mail guard on never starts before its catcher. Every old option path was an alias through 1.x, and is refused since each product's 2.0.0 (odoo-nix#99, frappe-nix#212).

Left alone, since neither product is clearly better: frappe-nix's `appsReconcile`, `renamedApps` and `replacedApps`, and odoo-nix's `layout.*`.

Both products also have `ide.enable`, which links `./.venv` to the development environment for editors: frappe-nix's (frappe-nix#156, default true) also generates a `pyrightconfig.json`; odoo-nix's, the original, seeds `.vscode/settings.json` and runs odoo-ls under `ide.languageServer`.

**Check:** `option-paths` (`lib.checks.optionPaths`, through [`lib.checks.conventions`](#tests)): every option the table names is declared in the development shell, not only as an alias, `mailpit.pop3.*` and `devguard.mail.{sender,unmute}` among them. `ports.{base,offset,worktreeSalt,http,db,smtp,mailUi}` are not read-only, and nothing visible is left in the `dev` tree. A hidden removed option there is allowed. odoo-nix has no `mailpit.pop3.*` or `devguard.mail.{sender,unmute}` yet, and lists them as `optionPaths.exceptions` (odoo-nix#122) until [odoo-nix#120](https://github.com/Avunu/odoo-nix/issues/120) adds them or drops them from this table.
