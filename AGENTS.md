# colors (`mbt-colors`)

`opraying/colors` is the Ring-0 color library (`native`, `js`, and `wasm`). It has no FFI and no dependencies beyond `moonbitlang/core`.

## Layout

| Path | Role |
| --- | --- |
| `Colors/` | Packed color, RGBA, CSS Color 4 parse and format, wide-gamut spaces |
| `ColorsBlend/` | Gamut mapping, mixing, Porter-Duff, blend modes, Delta E |
| `ColorsDesign/` | WCAG, APCA, CVD simulation, accessible scales and surface themes |
| `ColorsTerm/` | Terminal quantization and SGR formatting |
| `scripts/` | `ci.sh`, `pack-sdk.sh`, `test-sdk-consumer.sh`, `api-snapshot.sh` |
| `README.md`, `CHANGELOG.md` | Introduction and release notes |

## Invariants

- **Zero FFI and zero external dependencies**: No `extern` and nothing beyond `moonbitlang/core`.
- **All three targets stay green**: `native`, `js`, and `wasm` must pass `moon check --deny-warn`.
- **Single-process checking & loop bans**: `./scripts/ci.sh` checks each target once. Do not loop `moon check` per package and do not delete `_build` first.
- **No machine-local paths or credentials**: Resolve tools via `PATH` and `MOON_HOME`.

## Forced Recipes

| # | Situation | Command (from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R1 | Formatting | `moon fmt --check` | skipping the format gate |
| R2 | Whole-module check | `moon check --deny-warn --target native` and the same for `js` and `wasm` | per-package loops |
| R3 | Interfaces | `moon info` | hand-editing `pkg.generated.mbti` |
| R4 | Full CI gate (**once** at end) | `./scripts/ci.sh` | running `ci.sh` per save |
| R5 | Consumer SDK tarball | `./scripts/pack-sdk.sh --check` | packing without `--check` |

## Guardrails

- **Write-if-changed**: Keep `moon info` and `moon fmt` idempotent so a warm `moon check` stays incremental.
- **Regression check**: After editing scripts or this file, run `../../mbt-platforms/verify-script-ux.sh` and `../../mbt-platforms/bench-platforms.py --help`.

## Workspace, Temp Artifacts & Release

- **Shared external workspace (`mbt-workspace`)**: Develop, check, and test this repo as a member of the shared external workspace (`source "$HOME/.cache/mbt/workspaces/core/env.sh"`, initialized via `mbt-workspace ws init`) so all 32 `opraying/*` modules and consumers share one external `_build/` + `ccache`. Do not create or commit in-repo `_build/`, `.mooncakes/`, or `moon.work` (`mbt-workspace ws hygiene` enforces zero in-repo build artifacts); committed `moon.mod` keeps registry version pins only (never `path =` or machine-local paths).
- **Project-local temp & verification artifacts (`scratchpad/`)**: Place all agent-generated temporary files, verification logs, screenshots, recordings, and one-off scripts inside this repo's gitignored & `.moonignore`d `scratchpad/` directory — **never** write to `/tmp`, `$TMPDIR`, or `$HOME`. Never import from or commit `scratchpad/`.
- **Zero-bump daily dev & milestone releases**: Do **not** manually bump `version` in `moon.mod`, edit `pub fn version()`, tag `v*`, or run `moon publish` after edits. Use Conventional Commits (`feat:`, `fix:`, `feat!:` / `BREAKING CHANGE:` for public API removals or signature changes, `docs:`/`test:`/`chore:` for non-release commits) and keep `pkg.generated.mbti` synced (`moon info`). Versioning (`0.x`: breaking → minor, feat/fix → patch), `CHANGELOG.md`, downstream `moon work sync` pins, isolated `MOON_WORK=off` registry gate + `ci package-audit`, consumer acceptance (`holt`, `verx-studio`, `design-studio`), and publishing are automated at milestones via `mbt-workspace` (`milestone plan` → `milestone run` → `milestone remote`; see `mbt-workspace/RELEASE_FLOW.md`).
