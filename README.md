# Old Notification Popups

DMS plugin that brings back the classic v1.6.3 notification popups on DMS 2.x.
While enabled it suppresses the built-in popup manager and renders notifications
with the old popup layout instead.

## Features

- Classic v1.6.3 popup look and behavior.
- Uses your existing screen preferences for notification placement.
- Respects Dank Island: displays that are handled by the island are skipped.
- Saves and restores the built-in popup settings on enable/disable.

## Compatibility

| Component | Tested |
| --- | --- |
| DMS shell | v2.2-beta |
| Qt | 6.12.1 |
| Quickshell | 0.4.75 |
| Manifest requirement | `requires_dms: >=2.0.0` |

The QML sources are taken from the DMS v2.1 notification popup implementation.
Shell v2.2 changed `NotificationContextMenu`: `appName` and `desktopEntry` were
replaced by a single `notification` property. This repo already carries that fix.

If you install the plugin on a **v2.1 shell**, change in `NotificationPopup.qml`:

```qml
notification: notificationData
```

back to:

```qml
appName: notificationData?.appName ?? ""
desktopEntry: notificationData?.desktopEntry ?? ""
```

otherwise the component fails to compile with
`Cannot assign to non-existent property "notification"`.

## Installation

```bash
git clone https://github.com/ShadowCvrsxd/dms-old-notification-popups.git \
  ~/.config/dms/plugins/OldNotificationPopups
```

Then enable it:

```bash
dms plugins enable oldNotificationPopups
dms restart
```

Or open **Settings → Plugins**, find **Old Notification Popups** and toggle it on.

## How it works

`OldNotificationPopups.qml` is a `daemon` plugin. On load it:

1. Stores the current notification screen preferences in plugin data.
2. Writes a sentinel into `screenPreferences.notifications`, disables
   `showOnLastDisplay.notifications` and `notificationFocusedMonitor` so the
   built-in popup manager stays quiet.
3. Creates one `NotificationPopupManager` per selected screen.

On unload it restores the saved settings and clears the plugin data, so the
built-in popups come back automatically.

## Files

| File | Purpose |
| --- | --- |
| `plugin.json` | Plugin manifest (`id: oldNotificationPopups`, type `daemon`) |
| `OldNotificationPopups.qml` | Entry point, settings suppression and screen setup |
| `NotificationPopupManager.qml` | Per-screen popup stack |
| `NotificationPopup.qml` | Popup window and its context menu |

## Troubleshooting

Check whether the component compiled:

```bash
dms ipc call plugin-scan status oldNotificationPopups
```

- `loaded` — plugin is active.
- `unloaded` followed by a QML error — read the error; the most common one is
  the `NotificationContextMenu` mismatch described in Compatibility.

Re-scan after editing the files:

```bash
dms ipc call plugin-scan rescan oldNotificationPopups
```

## Uninstall

```bash
dms plugins disable oldNotificationPopups
rm -rf ~/.config/dms/plugins/OldNotificationPopups
dms restart
```

Disabling the plugin restores your original notification settings before the
files are removed.

## License

MIT. The QML sources originate from
[duxlabs-dev/dux-shell](https://github.com/duxlabs-dev/dux-shell),
Copyright (c) 2025 Avenge Media LLC.
