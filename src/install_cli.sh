#!/usr/bin/env bash
set -euo pipefail
arch="$1"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
case "$arch" in
  amd64) triple=x86_64-unknown-linux-gnu; uvsum=f5721ccf97321af0b405ca7d615a830a332848e3dfb293bcd93e95c829ab37a9; ruffsum=94b33791f48cd54ab35ad673a443a5c001d3e6d87effeaba9899070b700d45f3 ;;
  arm64) triple=aarch64-unknown-linux-gnu; uvsum=0fde2c32458c8679c6abfd391a99a3c313527d777859ac2331aa9882bff0aa9e; ruffsum=d4eea36ee6228f6c6bbcf0aea4ebf66fe0e595eedc6cffe628d7b8ba3623390f ;;
  *) exit 1 ;;
esac
cd "$tmp"
curl -fsSL --retry 3 "https://github.com/astral-sh/uv/releases/download/0.13.13/uv-$triple.tar.gz" -o uv.tar.gz
curl -fsSL --retry 3 "https://github.com/astral-sh/ruff/releases/download/0.17.6/ruff-$triple.tar.gz" -o ruff.tar.gz
printf '%s  uv.tar.gz\n%s  ruff.tar.gz\n' "$uvsum" "$ruffsum" | sha256sum -c -
tar -xzf uv.tar.gz
tar -xzf ruff.tar.gz
install -m 0755 "uv-$triple/uv" "uv-$triple/uvx" "ruff-$triple/ruff" /usr/local/bin/
install -d -m 0755 /etc/apt/keyrings
curl -fsSL --retry 3 https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /etc/apt/keyrings/githubcli-archive-keyring.gpg
gpg --batch --show-keys --with-colons /etc/apt/keyrings/githubcli-archive-keyring.gpg | grep -F '7F38BBB59D064DBCB3D84D725612B36462313325'
chmod 0644 /etc/apt/keyrings/githubcli-archive-keyring.gpg
printf 'deb [arch=%s signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main\n' "$arch" > /etc/apt/sources.list.d/github-cli.list
# Upstream Noble includes VS Code. Enable its official signed update repository.
curl -fsSL --retry 3 https://packages.microsoft.com/keys/microsoft.asc -o microsoft.asc
gpg --batch --show-keys --with-colons microsoft.asc | grep -F 'BC528686B50D79E339D3721CEB3E94ADBE1229CF'
gpg --batch --yes --dearmor -o /etc/apt/keyrings/kasm-microsoft.gpg microsoft.asc
chmod 0644 /etc/apt/keyrings/kasm-microsoft.gpg
rm -f /etc/apt/sources.list.d/vscode.list /etc/apt/sources.list.d/vscode.sources /etc/apt/sources.list.d/code.list /etc/apt/sources.list.d/code.sources
printf 'deb [arch=%s signed-by=/etc/apt/keyrings/kasm-microsoft.gpg] https://packages.microsoft.com/repos/code stable main\n' "$arch" > /etc/apt/sources.list.d/vscode.list
curl -fsSL --retry 3 https://repo.vivaldi.com/archive/linux_signing_key.pub -o vivaldi.asc
gpg --batch --yes --dearmor -o /etc/apt/keyrings/kasm-vivaldi.gpg vivaldi.asc
chmod 0644 /etc/apt/keyrings/kasm-vivaldi.gpg
printf 'deb [arch=%s signed-by=/etc/apt/keyrings/kasm-vivaldi.gpg] https://repo.vivaldi.com/archive/deb/ stable main\n' "$arch" > /etc/apt/sources.list.d/kasm-vivaldi.list
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends gh code vivaldi-stable
# Avoid duplicate repository definitions from the package post-install script.
rm -f /etc/apt/sources.list.d/vivaldi.list /etc/apt/sources.list.d/vivaldi.sources /etc/apt/sources.list.d/vivaldi-archive.list
# A package upgrade may restore a desktop entry.
for f in /usr/share/applications/code.desktop /usr/share/applications/code-url-handler.desktop /usr/share/applications/com.microsoft.VSCode.desktop "$HOME/Desktop/code.desktop"; do
    if [ -f "$f" ]; then sed -i '/^Exec=/s/ --no-sandbox\b//g' "$f"; fi
done
apt-get clean
rm -rf /var/lib/apt/lists/*
