# Kasm Images

Custom Ubuntu Noble (24.04) Kasm Workspaces desktop for Kasm 1.19.

## Added software

- 1Password desktop (AMD64 only)
- Python libraries and virtual environments
- Stable Rust and Cargo (read-only shared toolchain; per-user Cargo cache)
- 0xProto and RobotoMono Nerd Fonts
- Inkscape, XArchiver and thunar-archive-plugin
- Zsh, zoxide, jq and other CLI tools

## Builds

The GitHub Actions workflow builds AMD64 and ARM64 natively every Tuesday,
on main changes, and on manual dispatch. Pull requests build and smoke-test
without publishing. Both architectures must pass before the multi-architecture
rolling tag moves. Each run uses a fresh upstream rolling-weekly base and
uncached package installation.

Use `ghcr.io/dmptrluke/kasm-workspace-ubuntu-noble-desktop:1.19.0-rolling-weekly`
on Kasm 1.19. Older published tags are retained but no longer rebuilt.

Each successful run also publishes a unique `1.19.0-build-<run-id>-<attempt>`
multi-architecture tag. To roll back, change the workspace image to the
previous successful build tag (or its digest) and let Kasm pull it.
Build tags are unique by convention, not registry-enforced immutable tags.
The per-architecture tags are retained for inspection.

Smoke tests verify installed tools, selected packages, font discovery,
non-root execution, Rust permissions and offline compilation. They do not
replace launching a real Kasm desktop session on a staging deployment.

Nerd Fonts are deliberately pinned with SHA-256 digests. Update both digests
and the version together in src/install_fonts.sh. The 1Password APT
signing-key fingerprint is pinned; review any key rotation before changing it.
The shared Rust toolchain is refreshed by builds, not by ordinary users.

Based on [bySimpson/kasm-workspace-images](https://github.com/bySimpson/kasm-workspace-images).
