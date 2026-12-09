#!/usr/bin/env bash
set -euo pipefail
arch="$1"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export DEBIAN_FRONTEND=noninteractive

# Use vendor-signed repositories rather than the upstream direct DEB installers.
install -d -m 0755 /etc/apt/keyrings
curl -fsSL --retry 3 https://dl.google.com/linux/linux_signing_key.pub -o "$tmp/google.asc"
curl -fsSL --retry 3 https://packages.mozilla.org/apt/repo-signing-key.gpg -o "$tmp/mozilla.asc"
export GNUPGHOME="$tmp/gnupg"
install -d -m 0700 "$GNUPGHOME"
gpg --batch --import "$tmp/google.asc" "$tmp/mozilla.asc"
gpg --batch --export 4CCA1EAF950CEE4AB83976DCA040830F7FAC5991 > /etc/apt/keyrings/kasm-google.gpg
gpg --batch --export 35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3 > /etc/apt/keyrings/kasm-mozilla.gpg
test -s /etc/apt/keyrings/kasm-google.gpg
test -s /etc/apt/keyrings/kasm-mozilla.gpg
chmod 0644 /etc/apt/keyrings/kasm-{google,mozilla}.gpg

chrome_source() {
    printf 'deb [arch=%s signed-by=/etc/apt/keyrings/kasm-google.gpg] https://dl.google.com/linux/chrome/deb/ stable main\n' "$arch" > /etc/apt/sources.list.d/google-chrome.list
}
chrome_source
printf 'deb [arch=%s signed-by=/etc/apt/keyrings/kasm-mozilla.gpg] https://packages.mozilla.org/apt mozilla main\n' "$arch" > /etc/apt/sources.list.d/kasm-mozilla.list
cat > /etc/apt/preferences.d/kasm-firefox <<'EOF'
Package: firefox firefox-l10n-*
Pin: origin packages.mozilla.org
Pin-Priority: 1001
EOF
apt-get update
apt-get install -y --no-install-recommends google-chrome-stable firefox p11-kit-modules gimp vlc
chrome_source

# Adapted from Kasm release/1.19.0 Telegram installation. Ubuntu Noble
# and Resolute do not package telegram-desktop; upstream binary is x86-64.
if [ "$arch" = amd64 ]; then
    curl -fsSL --retry 3 https://telegram.org/dl/desktop/linux -o "$tmp/telegram.tar.xz"
    tar -xf "$tmp/telegram.tar.xz" -C /opt/
    test -x /opt/Telegram/Telegram
    ln -sf /opt/Telegram/Telegram /usr/local/bin/telegram-desktop
    curl -fsSL --retry 3 https://kasm-static-content.s3.amazonaws.com/icons/telegram.png -o /opt/Telegram/telegram_icon.png
    cat > /usr/share/applications/telegram.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Telegram Desktop
Exec=/opt/Telegram/Telegram -- %u
TryExec=/opt/Telegram/Telegram
Icon=/opt/Telegram/telegram_icon.png
Terminal=false
Categories=Network;InstantMessaging;
MimeType=x-scheme-handler/tg;
StartupWMClass=TelegramDesktop
EOF
else
    echo "Telegram Desktop: no supported native ARM64 package for this image"
fi

# Use vendor launchers and retain their sandbox defaults.
install -d "$HOME/Desktop"
for app in google-chrome firefox telegram; do
    if [ -f "/usr/share/applications/$app.desktop" ]; then
        install -m 0755 "/usr/share/applications/$app.desktop" "$HOME/Desktop/$app.desktop"
    fi
done
apt-get clean
rm -rf /var/lib/apt/lists/*
