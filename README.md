# Ppoppo CLI Releases

Pre-built binaries for [Ppoppo](https://ppoppo.com) Chat CLI Client (CCC).

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/hakchin/ppchat-releases/main/install.sh | sh
```

Custom install directory:

```bash
PPOPPO_INSTALL_DIR=~/.local/bin curl -fsSL https://raw.githubusercontent.com/hakchin/ppchat-releases/main/install.sh | sh
```

## Platforms

| Platform | Asset |
|----------|-------|
| Linux x86_64 | `ppchat-x86_64-unknown-linux-gnu.tar.gz` |
| Linux ARM64 | `ppchat-aarch64-unknown-linux-gnu.tar.gz` |
| macOS Intel | `ppchat-x86_64-apple-darwin.tar.gz` |
| macOS Apple Silicon | `ppchat-aarch64-apple-darwin.tar.gz` |

Releases at or after `v0.6.10` ship `ppchat-<triple>.tar.gz` and install a binary
named `ppchat`. Releases up to `v0.6.9` ship `ppoppo-<triple>.tar.gz` — the
installer only handles the `ppchat` form, so pin those manually if you need one.

## Manual Download

Download from [Releases](https://github.com/hakchin/ppchat-releases/releases/latest).
