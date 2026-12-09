# dissertation-thesis-classes

A registry of **thesis/dissertation output-format templates** (LaTeX document
classes and their companions) for the **dissertation vertical** of the dataimago
ecosystem.

A dissertation's terminal deliverable is an institution-formatted PDF. This repo
is the shared home for the institutional `.cls` files (and macros/examples) that
produce it, so that a dissertation author's AI can:

1. **Discover** whether a profile already exists for their institution,
2. **Use** it as-is (the common case): the house class plus the institution's
   profile, or
3. **Adapt** the house profile from the institution's written guidelines when
   none exists — and contribute it back.

This realizes the **3-mode `thesis.cls` strategy** (`shipped` / `vendored` /
`generated`) recorded in the dissertation hub wiki and the dataimago framework
wiki: this registry is the `shipped` source (the house class plus the
institution's profile), the starting point of `generated` (the house profile,
adapted from the author's guidelines), and the canonical place a `vendored`
class or a `generated` profile is normalized and (optionally) shared.

## Where it sits

```
~/GitHub/dataimago/dissertation/
├─ dissertation-ai            Level-2 onboarding hub (consumes this registry)
├─ dissertation-rpkg          LEGACY
├─ dissertation-thesis-classes  ◀── this repo
└─ dissertation-wiki? (no — hub wiki is dissertation-ai/wiki)
```

It is a **dissertation-level** asset (sibling of `dissertation-ai`). Other
verticals (e.g. SGPc) do not use thesis classes today; if thesis output ever
becomes cross-vertical, this can be promoted to an ecosystem-level repo without
changing the contract.

## Structure

```
registry.json                     machine-readable index (schemaVersion 2): `classes` (the house class; the CU class as legacy) and `profiles` (house + one per institution)
docs/discovery-contract.md        how the author's AI finds/selects/modifies a class for an L3 repo
docs/house-class-spec.md           spec for the house class + institution profiles (built under classes/dataimago-thesis/)
classes/dataimago-thesis/          the house class (LPPL 1.3c), its Quarto partials and filter, a synthetic example book
profiles/                          one YAML profile per institution (MIT), their schema, compiled .cfg files, snapshots
tools/                             CI checks and the TeX Live installer
classes/<institution-id>/          a vendored or legacy per-institution class (cu-boulder is legacy)
  ├─ thesis.cls                   the document class
  ├─ macros.tex                   companion macros (if any)
  ├─ README.md                    institution notes, version, source, engine
  └─ example/                     a buildable, synthetic sample document
```

## Consumers

- **`dissertation-ai` onboarding** — the interview's thesis-class question
  ("How should we format the dissertation PDF?") builds its options from
  `registry.json`: the house class with the profile for the author's institution
  (`shipped`, naming the institutions whose profile is `available` with `mode: shipped` here), their
  institution's own `.cls` (`vendored`), or a custom layout adapted from written
  guidelines starting at the house profile (`generated`). The hub reads a byte-identical copy; see `CLAUDE.md` for
  keeping it in step.
- **Level-3 generated apps** — for `shipped`, the author's AI takes the selected class from here and commits it in the per-user dissertation repo: the house class bundle
  (`classes/dataimago-thesis/`) and the institution's `.cfg` (`profiles/`), which
  live in different directories. The repo's PDF build (`build-thesis.yml`, Quarto + LuaLaTeX, XeLaTeX as the fallback) builds from those committed files and never reads this registry.
- **The author's AI (the Level-3 author harness)** — consults the discovery
  contract to use a shipped profile, adapt the house profile, or vendor a class within the author's own repo.
- **Repositories set up before the house class (before 2026-11-09)** — still build with the
  framework's earlier default `thesis.cls` in the author's book folder (not this registry's
  legacy `classes/cu-boulder/` class). Moving one to the house class is not supported: the
  author starts a new repository at the hub.
  [`docs/move-to-house-class.md`](docs/move-to-house-class.md), once a guide for the move,
  was retired on 2026-12-01 and now says so.

## Privacy

This registry ships **only** document classes, macros, and **synthetic** example
documents. **Never commit a real author's manuscript prose** here. (The included
`cu-boulder/example/` is the class's own upstream demonstration document — "a fake
thesis document" — not anyone's dissertation.)

## Contributing

A profile for an institution that has none is the most useful contribution to the house class (the hub offers only the `profiles` entries in `registry.json` with `mode: shipped`, which is `cu-boulder` today; a new profile is registered there by a maintainer after its profile PR merges): see [`CONTRIBUTING.md`](CONTRIBUTING.md) (how to contribute, the privacy rules, and how a maintainer reviews a fork pull request). The `thesis-format` skill does the conversion from a formatting guide: authors get it in their dissertation repository (`dissertation-app-template`), and a maintainer runs the copy in `.claude/skills/thesis-format/` here to seed institutions.

## Contributing a class

For an institution without a class of its own, contribute the files spec R21
lists (the profile YAML, its compiled `.cfg`, the required test config, the example
overlay and, if you can produce them, the snapshots; `CONTRIBUTING.md` step 6 has the
paths) as a profile PR; a maintainer then
appends its `profiles` entry to `registry.json` with `status: generated` and
`mode: generated`, and review promotes it to `status: available`,
`mode: shipped`. For an
author's own class (`vendored`), add `classes/<institution-id>/` with the `.cls`
(+ macros + a synthetic `example/`) and a `README.md`; a maintainer appends its
`classes` entry with `status: contributed` (archived and not offered). See `docs/discovery-contract.md`.

## Licensing

- **dataimago's own files** (this README, `CLAUDE.md`, `CONTRIBUTING.md`,
  `registry.json`, `docs/`, `profiles/`, `tools/`, `tests/`, `.github/`,
  each class directory's `README.md`, and the example book in
  `classes/dataimago-thesis/example/`) are MIT-licensed; see
  [`LICENSE`](LICENSE), whose scope paragraph lists them.
- **The house class** (`classes/dataimago-thesis/`: the `.cls`, the Lua generator and filter, the Quarto partials) is
  LPPL 1.3c, written fresh; its profiles, schema, checks and docs are MIT.
- **Classes contributed to the registry** from now on are licensed under the
  [LaTeX Project Public License 1.3c](https://www.latex-project.org/lppl/lppl-1-3c/)
  unless the class's own `README.md` says otherwise.
- **Third-party classes** keep their own terms. The repository license does
  not cover them, and dataimago does not relicense them. Each class's
  `README.md` records where it came from and what terms, if any, it carries
  (e.g. [`classes/cu-boulder/`](classes/cu-boulder/README.md)).
