---
title: Releases
description: How devops-nix is versioned and released, what a breaking change is, and how a product follows a release and goes back from one.
nav_title: Releases
order: 3
tags: [releases, versioning, ci]
updated: 2026-12-02
---

# Releases

devops-nix is released with [release-please](https://github.com/googleapis/release-please), as frappe-nix and odoo-nix are. A release is a `vX.Y.Z` tag on `main`, a GitHub release, and an entry in `CHANGELOG.md`.

## How a release is cut

`.github/workflows/release.yml` runs on every push to `main`. release-please keeps one release pull request open, `chore(main): release X.Y.Z`, which moves `version.txt`, `.release-please-manifest.json` and `CHANGELOG.md`, and standards-core's version in `standards/pyproject.toml` and `standards/standards_core/__init__.py` (release-please's extra files), so the distribution a product installs from a release's commit carries that release's version. Merging it tags `vX.Y.Z`, and `release.yml` fast-forwards the `release` branch to the tag, whatever its major. It never moves the branch any other way. The old `release-1` branch is frozen at its last release and will be deleted ([Rulesets](#rulesets)).

The version comes from the commits merged since the last release:

-   `fix:` makes a patch release, and `feat:` a minor one.
-   A breaking change makes a major one. It is marked as conventional commits mark it: `!` after the type, and a `BREAKING CHANGE:` footer that says what changed and what a product does about it.
-   `docs:`, `ci:`, `chore:`, `refactor:`, `test:` and `style:` release nothing by themselves.
-   A `Release-As: X.Y.Z` footer sets the version outright. The first release used it.

Dependabot's prefix follows what a bump ships ([Dependabot](conventions.md#dependabot)). The github-actions entry watches `.github/workflows` and the composite actions in `.github/actions`. Some of those pins ship: the composite actions' pins, and fetch-metadata in the reusable workflow. The rest run only in this repository's CI. An entry has one prefix, so every action bump is `fix(deps)` and cuts a patch release, even one that changes nothing for the products. That is accepted. The flake inputs and the prek hook revs reach no product, so their bumps are `chore(deps)`: each product `follows` this flake's nixpkgs and flake-parts, and its copy of `.pre-commit-config.yaml` is compared without `rev`.

The products mark a major differently: their `pr-policy` refuses `!` and BREAKING CHANGE, and a major is a deliberate `Release-As: N.0.0` footer ([Commits](conventions.md#commits)). This repository keeps `!` and the footer. Sharing their `committed.toml` ([#21](https://github.com/Avunu/devops-nix/issues/21)) does not change that: the refusal is in each product's `pr-policy`, not in `committed.toml`, and this repository has no `pr-policy`.

## What a breaking change is

A breaking change is anything a product's users could see: an option path, an environment variable, a log prefix, a generated file, or the layout under `secrets/`. A change that makes a product edit its own code to keep building is one too: a removed or renamed export, a new required argument, or a renamed input of the reusable workflow or an action.

A breaking change ships with a migration note, which is its BREAKING CHANGE footer and so its changelog entry, and with the products' pull requests opened alongside it. Neither product is left on a release it cannot move past.

## Before and after 1.0

The plan was to tag `v0.x.y` until both products had adopted the secrets toolkit and the devguard core, with breaking changes in minor releases. Both had adopted them before the first release, and both already depend on this repository in their own releases. So there is no 0.x line: the first release is `v1.0.0`, set by a `Release-As: 1.0.0` footer. From 1.0 on, a breaking change ships only in a major release.

## Before a release

The `downstream` job in `check.yml` builds frappe-nix's and odoo-nix's checks against the pull request's head. It has to pass before a release. `main` requires it, with `lint` and `checks`, so the release pull request cannot merge until it passes on the release's own commit.

The release pull request is pushed with `GITHUB_TOKEN`, and a push made with it starts no workflow. `release.yml` dispatches `check.yml` on it instead, while its `checks` check is missing on the head.

## Following a release

A product pins a release, never a commit of `main`:

-   The flake input at the release branch. `release` carries every release, so `github:Avunu/devops-nix/release` locks to the latest one. A product is kept safe by its pinned `flake.lock` and by CI, not by the branch name: Dependabot's nix entry moves the lock only when a release moves the branch, and the product's checks must pass before that pull request merges, a new major included.
-   The reusable workflow and the actions at a tag's commit, with the version in a comment, as every other action is pinned: `@<sha> # v1.0.0`. Dependabot's github-actions entry moves both. The reusable workflow may instead name the tag itself, `@v1.0.0`, which [CI](conventions.md#ci) allows for an Avunu reusable workflow.

Both products pin a release's commit, with its version in the comment ([CI](conventions.md#ci)).

### Moving a product onto `release`

frappe-nix, odoo-nix and wordpress-nix still read `github:Avunu/python-devops-nix`, and a product whose input reads that follows `main`: its lock holds whatever commit it last took, but a `nix flake update` takes `main`'s head, release or not. Changing the URL alone makes Nix relock the input at `release`'s head, which can leave the lock on a different commit from the product's other pins of this repository (odoo-nix's `standards-core-pins` check refuses that). Relocking at the commit the lock already holds changes nothing but the lock's `original`:

```sh
rev=$(jq -r '.nodes[.nodes.root.inputs["python-devops-nix"]].locked.rev' flake.lock)
sed -i 's|"github:Avunu/python-devops-nix"|"github:Avunu/python-devops-nix/release"|' flake.nix
nix flake lock --override-input python-devops-nix "github:Avunu/python-devops-nix/$rev"
```

The lock's `original` gains `"ref": "release"` and its `rev` stays. A later plain `nix flake lock` keeps it. The next release then reaches the product the usual way, through Dependabot or the product's own bump.

## Rulesets

Two rulesets make GitHub enforce the promises above: nothing but a fast-forward moves `release`, and a tag never moves. They match odoo-nix's. They do not exist yet: today the only ruleset protects `main`, and until they are created the promises rest on `release.yml`, whose fast-forward refuses anything but a fast-forward, and on nobody moving a tag by hand. Only a repository administrator can create them. Create them after deleting the frozen `release-1`, because the branch ruleset forbids deleting it:

```sh
gh api -X DELETE repos/Avunu/devops-nix/git/refs/heads/release-1

gh api -X POST repos/Avunu/devops-nix/rulesets --input - <<'EOF'
{
  "name": "release-* (fast-forward only)",
  "target": "branch",
  "enforcement": "active",
  "conditions": {
    "ref_name": {
      "include": ["refs/heads/release", "refs/heads/release-*"],
      "exclude": ["refs/heads/release-please--*"]
    }
  },
  "rules": [{ "type": "deletion" }, { "type": "non_fast_forward" }]
}
EOF

gh api -X POST repos/Avunu/devops-nix/rulesets --input - <<'EOF'
{
  "name": "v* tags",
  "target": "tag",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["refs/tags/v*"], "exclude": [] } },
  "rules": [{ "type": "deletion" }, { "type": "update" }, { "type": "non_fast_forward" }]
}
EOF
```

The branch ruleset excludes `release-please--*`, the release pull request's branch, which release-please force-pushes. It has no update rule: `release.yml`'s fast-forward job moves `release` with `GITHUB_TOKEN`, so no bypass actor is needed.

## Rollback

Rollback is the product's: it pins a base revision. A product that needs to go back moves its pin to an earlier release, the flake input's lock or the `uses:` commit, and nothing here changes. Tags are not moved or deleted, and a bad release is fixed by the next one ([Rulesets](#rulesets)).
