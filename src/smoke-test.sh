#!/usr/bin/env bash
set -euo pipefail
test "$(id -u)" = 1000
test -x /dockerstartup/set_user_permission.sh
test "$(getent passwd kasm-user | cut -d: -f7)" = /bin/zsh
test -s /home/kasm-default-profile/.zshrc
test ! -w /opt/rustup
test ! -w /opt/rust-toolchain-bin
for tool in zsh zoxide fzf batcat jq git python3 rustc cargo inkscape xarchiver; do
    command -v "$tool"
done
python3 -c 'import bs4, venv'
fonts="$(fc-list)"
grep -qi '0xProto' <<< "$fonts"
grep -qi 'RobotoMono' <<< "$fonts"
case "$(dpkg --print-architecture)" in
    amd64) dpkg-query -W -f='${Status}\n' 1password | grep -qx 'install ok installed' ;;
    arm64) ;;
    *) exit 1 ;;
esac
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
export CARGO_HOME="$tmp/cargo"
cargo new --quiet --bin smoke
cd smoke
cargo run --quiet --offline
