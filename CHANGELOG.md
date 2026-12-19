# Changelog

## [1.0.0] - 2026-12-15

### Added
- Complete migration from XFCE to Cinnamon on Instabox Debian 13
- Chrome Remote Desktop v159 single-process mode via systemd
- Operational scripts: start/stop/restart/status/pair/repair
- Systemd override with Cinnamon environment variables
- Session launcher with proper XDG vars for Nemo desktop
- Instabox desktop launcher patched for Cinnamon
- Autostart config disabling screensaver & idle
- XFCE purge (30 packages) + orphan library cleanup
- User config cleanup (~/.config/xfce4, themes, cache)
- Missing recommended packages installed (xapp-sn-watcher, libcanberra-pulse, portals, etc.)

### Fixed
- Nemo desktop "session is not cinnamon" warning → added XDG_SESSION_DESKTOP, DESKTOP_SESSION, XDG_CURRENT_DESKTOP
- cinnamon-session-binary process name detection → use pgrep -f pattern
- GNOME Terminal launch on display :1 verified working
- Screenshot capture (scrot) verified 1920x1200

### Removed
- XFCE completely (packages, configs, themes, libraries)
- GOST/Ngrok/Railway tunnel dependency (original cinnamon-on-daytona requirement)
- LightDM service (disabled, CRD manages display)

### Security
- PIN 123456 used for both CRD authentication and screen unlock
- CRD runs as user (UID 1000), not root
- No inbound ports opened
