# Architecture Detail

## Process Tree (CRD Single-Process Mode)

```
chrome-remote-desktop@user.service
├─ PID 14351: /usr/bin/python3 /opt/google/chrome-remote-desktop/chrome-remote-desktop --child-process --config=... --start
│  ├─ PID 14369: wireplumber --profile chrome-remote-desktop
│  ├─ PID 14379: /usr/lib/xorg/Xorg :20 -auth /data/home/.Xauthority -nolisten tcp -noreset -logfile /dev/null -verbose 3 -configdir /data/tmp/chrome_remote_desktop_... -config /data/tmp/chrome_remote_desktop_.../none
│  ├─ PID 14411: /bin/sh -c /etc/chrome-remote-desktop-session
│  │  └─ PID 14413: /usr/lib/x86_64-linux-gnu/cinnamon-session/cinnamon-session-binary
│  │      ├─ cinnamon-settings-daemon (power, keyboard, background, color, media-keys, smartcard, wacom, xsettings, a11y, clipboard, housekeeping)
│  │      ├─ muffin (window manager, embedded in cinnamon process)
│  │      ├─ nemo-desktop
│  │      ├─ polkit-gnome-authentication-agent-1
│  │      └─ gnome-keyring-daemon
│  ├─ PID 14414: /opt/google/chrome-remote-desktop/chrome-remote-desktop-host --host-config=- --ssh-auth-sockname=/run/user/1000/crd_ssh_auth_sock --signal-parent
│  └─ PID 14420: crashpad-handler ...
```

## Environment Variables (Critical)

Set di 3 tempat (harus konsisten):

| Variable | Value | Location |
|----------|-------|----------|
| `XDG_SESSION_DESKTOP` | `cinnamon` | `/etc/chrome-remote-desktop-session`, systemd override, instabox-desktop |
| `DESKTOP_SESSION` | `cinnamon` | sama di atas |
| `XDG_CURRENT_DESKTOP` | `X-Cinnamon` | sama di atas |
| `GDK_BACKEND` | `x11` | sama di atas |
| `XDG_SESSION_TYPE` | `x11` | sama di atas |

**Why**: Nemo desktop memeriksa `XDG_CURRENT_DESKTOP` untuk menentukan apakah akan menampilkan desktop icons. Tanpa `X-Cinnamon`, Nemo fallback ke mode generic.

## Xorg Configuration (Dummy Driver)

CRD membuat config otomatis di `/data/tmp/chrome_remote_desktop_<random>/none`:
```ini
Section "Device"
    Identifier "DummyDevice"
    Driver "dummy"
    VideoRam 256000
EndSection

Section "Monitor"
    Identifier "DummyMonitor"
    HorizSync 28.0-80.0
    VertRefresh 48.0-75.0
EndSection

Section "Screen"
    Identifier "DummyScreen"
    Device "DummyDevice"
    Monitor "DummyMonitor"
    DefaultDepth 24
    SubSection "Display"
        Depth 24
        Virtual 1920 1200
    EndSubSection
EndSection
```

Display number: `:20` (hardcoded di CRD host)

## Audio Pipeline

```
Chrome Remote Desktop Host
        │
        ▼
WirePlumber (profile: chrome-remote-desktop)
        │
        ├─► PipeWire → Virtual Sink (monitor) → CRD encodes → Google Relay
        │
        └─► PipeWire → Virtual Source (mic) ← CRD decodes ← Google Relay
```

Profile `chrome-remote-desktop` didefinisikan di `/usr/share/wireplumber/main.lua.d/50-chrome-remote-desktop.lua` (dibawa paket CRD).

## Systemd Unit Analysis

File: `/usr/lib/systemd/system/chrome-remote-desktop@.service` (dari paket CRD)

```ini
[Unit]
Description=Chrome Remote Desktop instance for %i
After=network.target

[Service]
Type=notify
User=%i
Group=%i
Environment=HOME=/home/%i
ExecStart=/opt/google/chrome-remote-desktop/chrome-remote-desktop --start
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
```

**Key**: `Type=notify` — CRD parent process mengirim `sd_notify("READY=1")` setelah Xorg + session siap. Override `10-cinnamon.conf` hanya menambah `Environment=` vars.

## Network Flow

```
User Browser (https://remotedesktop.google.com/access)
        │ HTTPS/WSS
        ▼
Google CRD Signaling Servers (STUN/TURN/Relay)
        │ Encrypted P2P (WebRTC data channels)
        ▼
Instabox Sandbox: chrome-remote-desktop-host (PID 14414)
        │ Local UNIX socket / shared memory
        ▼
Xorg :20 → Capture framebuffer → VP8/VP9 encode → WebRTC
        ▲
        │
Cinnamon Session (muffin + nemo + apps)
```

**No inbound ports needed** — semua outbound HTTPS/WSS ke Google infrastructure.

## File Locations Summary

| File | Purpose |
|------|---------|
| `/usr/local/bin/cinnamon-crd` | Main CLI wrapper |
| `/usr/local/lib/cinnamon-crd/*.sh` | Operational scripts |
| `/etc/chrome-remote-desktop-session` | Session launcher (env + cinnamon-session) |
| `/etc/systemd/system/chrome-remote-desktop@user.service.d/10-cinnamon.conf` | Systemd env override |
| `/usr/local/bin/instabox-desktop` | Instabox launcher (VNC fallback, patched for Cinnamon) |
| `~/.config/autostart/cinnamon-on-daytona-settings.desktop` | Disable screensaver/idle |
| `~/.config/chrome-remote-desktop/host#*.json` | CRD pairing config (created after pair) |
| `/data/tmp/chrome_remote_desktop_*/none` | Xorg dummy config (ephemeral) |
| `/tmp/.X20-lock`, `/tmp/.X11-unix/X20` | X display lock/socket |
