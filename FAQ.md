# Frequently Asked Questions

## General

### Q: Mengapa tidak pakai VNC seperti instalasi Instabox default?
A: Chrome Remote Desktop memberikan:
- Akses via browser tanpa client tambahan
- Relay Google (bypass NAT/firewall, no port forwarding)
- Better compression (VP8/VP9) vs VNC raw
- Clipboard sync, audio redirect built-in
- Mobile app resmi tersedia

### Q: Bisa pakai display :1 seperti VNC default?
A: CRD single-process **hardcoded display :20**. Xorg dummy driver dibuat otomatis oleh `chrome-remote-desktop-host`. Tidak bisa diganti.

### Q: Apakah LightDM masih dibutuhkan?
A: **Tidak**. LightDM di-install sebagai dependensi `cinnamon-desktop-environment` tapi service-nya di-disable. CRD manage display sendiri via Xorg :20.

## Pairing & Authentication

### Q: Kode pairing expired / device hilang di Google
A: Normal. Kode one-time use. Generate baru di https://remotedesktop.google.com/headless lalu:
```bash
sudo cinnamon-crd repair '<KODE_BARU>' '123456'
```

### Q: Bisa ganti PIN?
A: Ya. Pairing ulang dengan PIN baru:
```bash
sudo cinnamon-crd repair '<KODE_BARU>' 'PIN_BARU_6_DIGIT'
```
PIN harus 6 digit numerik (batasan CRD).

### Q: Device muncul tapi "Offline"
A: Cek:
1. `sudo cinnamon-crd status` — unit active?
2. `journalctl -u chrome-remote-desktop@user.service -f` — error?
3. Firewall/VPN block outbound HTTPS/WSS ke Google?

## Display & Session

### Q: Resolusi tidak 1920x1200
A: CRD menyesuaikan client. Default virtual 1920x1200 di Xorg dummy config. Di UI CRD toolbar → "Resize" atau full-screen browser.

### Q: Nemo desktop icons tidak muncul
A: Pastikan env vars di `/etc/chrome-remote-desktop-session`:
```bash
export XDG_SESSION_DESKTOP=cinnamon
export DESKTOP_SESSION=cinnamon
export XDG_CURRENT_DESKTOP=X-Cinnamon
```
Lalu `sudo cinnamon-crd restart`.

### Q: Theme terlihat aneh / GTK warning
A: Install missing:
```bash
sudo apt install -y xdg-desktop-portal-gtk xdg-desktop-portal-xapp \
  libcanberra-pulse gnome-themes-extra
sudo cinnamon-crd restart
```

### Q: Audio tidak keluar
A: CRD pakai WirePlumber profile `chrome-remote-desktop`. Cek:
```bash
wpctl status
# Harus ada sink/source "Chrome Remote Desktop"
```
Restart: `systemctl --user restart wireplumber` lalu `sudo cinnamon-crd restart`.

## Scripts & Operations

### Q: `cinnamon-crd status` menunjukkan "Desktop session: not running" tapi CRD active
A: Health check memakai `pgrep -f '/cinnamon-session/cinnamon-session-binary'`. Jika session crash tapi systemd unit masih up, status akan mismatch. Fix: `sudo cinnamon-crd restart`.

### Q: Bisa jalanin multiple CRD sessions?
A: **Tidak** di single-process mode. Satu user = satu display :20. Multi-user butuh multi-process mode (systemd template `chrome-remote-desktop@.service` per user).

### Q: Log di mana?
```bash
# Systemd unit log
journalctl -u chrome-remote-desktop@user.service -f

# CRD host log (stderr ke systemd)
journalctl -u chrome-remote-desktop@user.service -o cat

# Xorg log
cat /data/tmp/chrome_remote_desktop_*/Xorg.20.log 2>/dev/null | tail

# Cinnamon session log
# Tidak terpusat — lihat journalctl --user (butuh login user session)
```

## Troubleshooting Lanjutan

### Q: `chrome-remote-desktop-host` crash berulang
A: Cek crashpad database:
```bash
ls -la /run/user/1000/crd_crashpad/
```
Hapus dan restart:
```bash
sudo cinnamon-crd stop
rm -rf /run/user/1000/crd_*
sudo cinnamon-crd start
```

### Q: Xorg dummy driver tidak ketemu
A: 
```bash
ls /usr/lib/xorg/modules/drivers/dummy_drv.so
# Jika tidak ada:
sudo apt install --reinstall xserver-xorg-video-dummy
```

### Q: `systemd` unit failed dengan "Permission denied" PAM
A: User `user` harus bisa login PAM. Cek:
```bash
getent passwd user
groups user
# Harus ada: user : user (1000) + groups: sudo, video, render, audio, plugdev
```

## Migration dari cinnamon-on-daytona (Daytona)

### Q: Bisa pakai di Daytona?
A: Scripts asli `cinnamon-on-daytona` made for Daytona + GOST tunnel. Repo ini **adaptasi untuk Instabox native** (no tunnel). Perbedaan:
- Tidak ada GOST/Ngrok/Railway config
- Display :20 (CRD) bukan :1 (VNC)
- Instabox desktop launcher patched
- Systemd unit langsung, tidak via Daytona agent

## Uninstall

### Q: Cara bersih-bersih total?
```bash
sudo cinnamon-crd stop
sudo systemctl disable chrome-remote-desktop@user.service

sudo rm -f /usr/local/bin/cinnamon-crd /usr/local/bin/instabox-desktop
sudo rm -rf /usr/local/lib/cinnamon-crd
sudo rm -f /etc/chrome-remote-desktop-session
sudo rm -rf /etc/systemd/system/chrome-remote-desktop@user.service.d

sudo apt purge -y cinnamon-desktop-environment chrome-remote-desktop \
  xserver-xorg-video-dummy lightdm gnome-terminal \
  xapp-sn-watcher libcanberra-pulse xdg-desktop-portal-gtk \
  xdg-desktop-portal-xapp switcheroo-control alsa-utils \
  wireplumber gnome-disk-utility
sudo apt autoremove --purge -y

rm -rf /data/home/.config/chrome-remote-desktop \
  /data/home/.local/state/cinnamon-crd \
  /data/home/.config/autostart/cinnamon-on-daytona-settings.desktop
```
