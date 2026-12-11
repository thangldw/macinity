# Macinity

A native macOS workspace for monitoring and everyday Mac utilities: live system and hardware monitoring,
Wi-Fi/LAN diagnostics, storage and app management with recovery, and a set of utilities, all local-first.
Developed by [thangldw](https://thangldw.github.io/) & Codex.

**Latest release:** [Macinity 3.2.0](https://github.com/thangldw/macinity/releases/tag/v3.2.0)
(2026-11-17). macOS 13 or later, Apple silicon (arm64) and Intel (x86_64). UI in English, Vietnamese,
Japanese and Simplified Chinese.

## Features

- **Monitoring:** processes with trends, CPU and memory, disk and network rates, battery and thermal
  state, an optional menu-bar status and a menu-bar quick panel.
- **Hardware:** machine profile, available mapped CPU/GPU temperatures, fan RPM, battery temperature and
  observed system power, each shown with freshness or as missing.
- **Wi-Fi/LAN:** interface, IP, gateway, DNS, media and carrier, Wi-Fi signal, channel and link rate,
  and nearby scans on request.
- **Network measurements:** DNS and TCP 443 checks to a destination you enter, and 20-probe ICMP
  latency, loss and jitter, run by button and cancellable.
- **Health:** optional, bounded local history with median baselines, sensor charts with JSON/CSV export,
  opt-in alerts with Open and Snooze, and a weekly Mac report.
- **Action Center, Smart Diagnostics, Work Profiles:** favorites and recent workflows, timestamped
  explanations of observed CPU, memory, storage and network conditions, and previewed workspace, audio
  and Keep Awake steps.
- **Storage and projects:** folder allocation, duplicate candidates, near-duplicate photo review,
  rebuildable artifacts in selected roots, developer workspace and growth checkpoints.
- **Applications and recovery:** app dossiers and evidence-linked leftovers, installer evidence and
  comparisons, reviewed moves to the Trash and restore to an unoccupied original path.
- **Utilities:** startup and background items, Keep Awake, external drives and file locks, ports, batch
  rename with preview and undo, SHA-256, folder comparison, package and runtime inspection, opt-in
  clipboard history with local snippets, `macinity://` links and ⌘K tool search.

Nothing is deleted automatically: evidence is not deletion permission, and removals go to the Trash only
after you confirm. CPU priority changes need explicit review.

## Install

1. Download `Macinity-3.2.0.dmg` and its SHA-256 file from the
   [release page](https://github.com/thangldw/macinity/releases/tag/v3.2.0) and verify the checksum.
2. Open the disk image, read the first-launch guide and drag `Macinity.app` into Applications.
3. The release is ad-hoc signed and **not notarized**. If macOS blocks the first launch, use
   **System Settings → Privacy & Security → Open Anyway**. Do not disable Gatekeeper or remove the
   quarantine attribute.

Upgrades keep your data: the bundle identifier and the Application Support directory are unchanged.
There is no Homebrew install; `packaging/homebrew/macinity.rb` is an unpublished draft cask.

## Privacy and limits

No account, telemetry, analytics, automatic deletion or cloud sync. Network probes contact only the
destinations you enter, and the update check contacts GitHub. Permissions widen what Macinity can see,
never what it may delete.

Sensor mappings depend on the Mac model; link rate is not Internet speed; snapshots do not establish
exclusive bytes; connection observations are not a firewall. Physical Intel/macOS 13 and Ethernet
hardware, full VoiceOver, the current foreground resource profile and native notification delivery are
not yet verified. See [PRIVACY.md](PRIVACY.md), [SECURITY.md](SECURITY.md) and
[release readiness](docs/production/RELEASE-READINESS.md).

## Build from source

Requires Swift 6 and a full Xcode install. From `apps/macinity`:

```sh
swift test
./scripts/test_monitoring.sh
./scripts/lint_localizations.swift
./scripts/build_universal.sh
./scripts/build_dmg.sh
./scripts/verify_release.sh --allow-adhoc   # structural integrity, not Apple notarization
```

The app is written to `dist/Macinity.app`.

## Documentation

[User guide](docs/USER-GUIDE.md) · [Architecture](docs/ARCHITECTURE.md) ·
[Operations](docs/OPERATIONS.md) · [Release operations](docs/OPERATIONS-RELEASE.md) ·
[Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [Design](DESIGN.md)

Earlier releases remain in the [GitHub release history](https://github.com/thangldw/macinity/releases).

## License

[Apache License 2.0](LICENSE). See [NOTICE](NOTICE).
