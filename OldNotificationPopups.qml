import QtQuick
import Quickshell
import qs.Common

Item {
    id: root

    property string pluginId: ""
    property var pluginService: null

    readonly property string _sentinel: "__dms_old_notification_popups__"

    property var _screens: []
    property var _savedScreenPreferences: null
    property var _savedShowOnLastDisplay: null
    property bool _savedNotificationFocusedMonitor: false
    property bool _suppressing: false

    Component.onCompleted: {
        const saved = _loadRestoreState();
        const currentPrefs = SettingsData.screenPreferences || {};
        const suppressed = _hasSentinel(currentPrefs);
        _savedScreenPreferences = suppressed
            ? _validPreferences(saved?.screenPreferences || currentPrefs)
            : _validPreferences(currentPrefs);
        _savedShowOnLastDisplay = suppressed
            ? (saved?.showOnLastDisplay || SettingsData.showOnLastDisplay || {})
            : (SettingsData.showOnLastDisplay || {});
        _savedNotificationFocusedMonitor = suppressed
            ? (saved?.notificationFocusedMonitor ?? false)
            : SettingsData.notificationFocusedMonitor;
        _screens = _resolveScreens(_savedScreenPreferences, _savedShowOnLastDisplay);
        _suppressBuiltInPopups();
    }

    Component.onDestruction: _restoreBuiltInPopups()

    function _hasSentinel(prefs) {
        return Array.isArray(prefs?.notifications) && prefs.notifications.includes(_sentinel);
    }

    function _validPreferences(prefs) {
        const out = Object.assign({}, prefs || {});
        if (!Array.isArray(out.notifications) || out.notifications.length === 0 || out.notifications.includes(_sentinel))
            out.notifications = ["all"];
        return out;
    }

    function _loadRestoreState() {
        if (!pluginService || !pluginId)
            return null;
        const saved = pluginService.loadPluginData(pluginId, "restoreState", null);
        return saved && typeof saved === "object" ? saved : null;
    }

    function _resolveScreens(prefs, show) {
        const all = (typeof ShellLayout !== "undefined" && ShellLayout.realScreens) ? ShellLayout.realScreens : (Quickshell.screens || []);
        const wanted = prefs ? prefs.notifications : ["all"];
        let base = (!wanted || wanted.length === 0 || wanted.includes("all"))
            ? all
            : all.filter(screen => SettingsData.isScreenInPreferences(screen, wanted));
        if (base.length === 0 && show && show.notifications && all.length === 1)
            base = all;
        return SettingsData.dankIslandEnabled && typeof SettingsData.dankIslandHandlesNotifications === "function"
            ? base.filter(screen => !SettingsData.dankIslandHandlesNotifications(screen))
            : base;
    }

    function _suppressBuiltInPopups() {
        if (_suppressing)
            return;
        _suppressing = true;
        if (pluginService && pluginId) {
            pluginService.savePluginData(pluginId, "restoreState", {
                "screenPreferences": _savedScreenPreferences,
                "showOnLastDisplay": _savedShowOnLastDisplay,
                "notificationFocusedMonitor": _savedNotificationFocusedMonitor
            });
        }
        const prefs = Object.assign({}, _savedScreenPreferences || {});
        prefs.notifications = [_sentinel];
        SettingsData.screenPreferences = prefs;
        const show = Object.assign({}, _savedShowOnLastDisplay || {});
        show.notifications = false;
        SettingsData.showOnLastDisplay = show;
        SettingsData.notificationFocusedMonitor = false;
    }

    function _restoreBuiltInPopups() {
        if (!_suppressing)
            return;
        _suppressing = false;
        SettingsData.screenPreferences = _savedScreenPreferences;
        SettingsData.showOnLastDisplay = _savedShowOnLastDisplay;
        SettingsData.notificationFocusedMonitor = _savedNotificationFocusedMonitor;
        if (pluginService && pluginId)
            pluginService.savePluginData(pluginId, "restoreState", null);
    }

    Variants {
        model: root._screens
        delegate: NotificationPopupManager {}
    }
}
