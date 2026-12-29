# Forumer test matrix and release evidence — v0.2.5

This document separates **source-level checks**, **unit tests**, **integration runs**, **cross-builds**, and **real runtime validation**. Passing one category does not prove another. Source: `hardening/v0.2.5`, 2026-10-18.

## Test and build commands

| Test | Command | What it checks |
|---|---|---|
| C++ core | `./scripts/test-core.sh` | Post validation, identity, encrypted persistence, sync, flood gates, forums. |
| Markdown | `node scripts/test-markdown.mjs` | QML content rendering sanitization. |
| Links | `node scripts/test-links.mjs` | Invite, intent, and external link validation. |
| Phase A handler | `node scripts/test-phase-a-handler.mjs` | Source ordering of MediaAsk token budget before preview, queued responses and Storage exists call. |
| Log safety | `node scripts/test-log-safety.mjs` | Scrubber/logging shape, three A5 sensitive diagnostic patterns, identifier-leak detector behavior. |
| Image pipeline | `./scripts/test-image-pipeline.sh` | PNG/JPEG processing, resize, metadata stripping and pixel guard. |
| Headless view | `nix build .#integration-test -L` | QML launch/navigation smoke tests. |
| Local module | `nix build -L` | Native Logos module build. |
| Standalone | `nix build .#ui-dev -L` | Standalone Forumer/host launcher build. |
| Windows package | `nix build .#packages.x86_64-windows.lgx-portable -L` (on x86_64 Linux) | The package a released Basecamp installs. Plain `.lgx` is a `-dev` variant, which only development builds accept. |
| Delivery for Windows | `nix build .#packages.x86_64-windows.delivery-lgx-portable -L` (on x86_64 Linux) | Delivery with `rln_module` optional. |

## Automated CI workflows

- `.github/workflows/ci.yml` — core, JS safety guards, image pipeline and native module builds on Linux/macOS.
- `.github/workflows/e3-ui.yml` — headless QML smoke suite.
- `.github/workflows/e3-two-node-manual.yml` — **manual**, shared `logos.dev` network; synthetic accounts only; two-node public topic/reply/restart sync and three-node private-forum sync/non-member isolation; only short-lived summary artifact (seven days). **Never treat this as isolated network CI.**
- `.github/workflows/windows-build.yml` — **manual**, cross-builds the Windows packages on Linux, then installs the released Basecamp on a Windows machine and checks that Forumer loads, opens its database and joins `logos.dev`. It posts nothing.
- `.github/workflows/release.yml` — on `v*` tag, attach Linux x86_64, macOS arm64 and Windows x86_64 LGX plus SHA256 files, and Delivery for Windows. It fails if a package lacks the variant a released Basecamp installs.

## Evidence available at documentation time

| Area | Status | Qualification |
|---|---|---|
| A1 digest flood | Pass, with pre-fix regression | Budget checked before held-set scan. |
| A2 empty range cooldown | Pass, with pre-fix regression | Cooldown charged only when an answer is issued. |
| A3 MediaAsk | Partial | Token bucket, static ordering guard; no complete handler/queued-callback flood stress run. |
| A5 log safety | Improved, tests/builds green | New sanitization at three call sites and CI regression checks; not full-host output audit. |
| E2 image pipeline | Pass (PNG/JPEG) | WebP CI decode unverified. |
| Video posts | Partial | Core type and size checks pass. Opened from the card on one instance. Peer-to-peer transfer unproven; WebM and the composer messages not verified on screen. |
| E3 public multi-node | Pass on shared-network manual Actions #2 | Signed topic, cross-peer reply, restart/catch-up. |
| E3 private forum | Pass on shared-network manual Actions #2 | Three independent synthetic identities, member sync and non-member isolation. |
| Linux/macOS module builds | Pass on CI | Platform build is not release installer acceptance testing. |
| Windows x86_64 build and run | Pass on manual Actions #4 | Loads in Basecamp 0.4.2 on Windows and joins `logos.dev`; no posting, media or Package Manager install. |
| Official Logos Testnet 0.4 | Run before each release | Forumer 0.3.3 targets it; the results are recorded in `docs/releases/v0.3.3.md`. |
| Windows distribution in release workflow | Packaged | Windows x86_64 LGX is included in the tag workflow; with the Delivery build it needs; installing through Package Manager is not tested. |
| Basecamp image-provider PR #514 | Not merged at review time | Target Basecamp must include required image-provider patch. |
| Sender transport-failure persistence | Deferred | An explicit injected sender-offline test was not completed. |

## E3 security posture

The manual E3 workflow publishes **synthetic** content to a **shared** network, so content is not guaranteed ephemeral. It does not publish real personas or invites. It uploads a short result summary, not test profile directories or raw backend logs. GitHub Actions **job logs** have their own retention settings: a seven-day artifact limit does not imply seven-day job-log retention. Review any failed job logs before sharing; sanitize source paths, addresses, invites, and full identifiers.

## How to record a release verification

Document: date/UTC, tested commit SHA, Basecamp build/version, Delivery and Storage versions, network preset, platform/architecture, test command or CI run URL, observed pass/fail and known gaps. For a private test, use synthetic one-time keys. Never publish actual recovery phrases, private-forum invite links, unredacted account state or profiles.
