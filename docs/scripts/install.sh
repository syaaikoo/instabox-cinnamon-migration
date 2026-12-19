#!/bin/bash
# Instabox Cinnamon + CRD Installer
# Run with: sudo ./install.sh

set -eu
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "📦 Installing Cinnamon + CRD operational scripts..."

# 1. Install operational scripts
install -d -m 0755 /usr/local/lib/cinnamon-crd
for f in cinnamon-crd cinnamon-crd-start.sh cinnamon-crd-stop.sh \
         cinnamon-crd-restart.sh cinnamon-crd-pair.sh cinnamon-crd-status.sh; do
  install -m 0755 "$SRC/$f" "/usr/local/lib/cinnamon-crd/$f"
done
ln -sfn /usr/local/lib/cinnamon-crd/cinnamon-crd /usr/local/bin/cinnamon-crd

# 2. Install session launcher
install -m 0755 "$SRC/chrome-remote-desktop-session" /etc/chrome-remote-desktop-session

# 3. Install systemd override
install -d -m 0755 /etc/systemd/system/chrome-remote-desktop@user.service.d
install -m 0644 "$SRC/10-cinnamon.conf" \
  /etc/systemd/system/chrome-remote-desktop@user.service.d/10-cinnamon.conf

# 4. Install Instabox desktop launcher (patched for Cinnamon)
install -m 0755 "$SRC/instabox-desktop" /usr/local/bin/instabox-desktop

# 5. User autostart settings
USER_HOME="/data/home"
install -d -m 0755 "$USER_HOME/.config/autostart" \
  "$USER_HOME/.config/chrome-remote-desktop" \
  "$USER_HOME/.local/state/cinnamon-crd"
install -m 0644 "$SRC/cinnamon-on-daytona-settings.desktop" \
  "$USER_HOME/.config/autostart/cinnamon-on-daytona-settings.desktop"
chmod 700 "$USER_HOME/.config/chrome-remote-desktop" "$USER_HOME/.local/state/cinnamon-crd"
chown -R user:user "$USER_HOME/.config" "$USER_HOME/.local" 2>/dev/null || true

# 6. Reload systemd & disable LightDM
systemctl daemon-reload
systemctl disable --now lightdm.service >/dev/null 2>&1 || true

echo "✅ Install selesai."
echo "   Jalankan: sudo cinnamon-crd --help"
echo "   Lalu pairing: sudo cinnamon-crd pair '<KODE>' '123456'"
echo "   Start: sudo cinnamon-crd start"
