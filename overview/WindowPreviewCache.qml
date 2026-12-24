pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

// Keeps in-memory window preview grabs alive across Overview open/close cycles.
// Inactive Wayland workspaces can export a uniform white frame after idling;
// reusing the last valid non-white grab prevents blank white cards in Super+Tab.
Singleton {
    id: root

    property var entries: ({})

    function normalizeKey(address) {
        return String(address ?? "").trim().toLowerCase();
    }

    function urlFor(address) {
        const key = root.normalizeKey(address);
        if (key.length === 0)
            return "";
        const entry = root.entries[key];
        return entry && entry.url ? String(entry.url) : "";
    }

    function store(address, grabResult) {
        const key = root.normalizeKey(address);
        if (key.length === 0 || !grabResult || !grabResult.url)
            return;
        const next = Object.assign({}, root.entries);
        next[key] = {
            grab: grabResult,
            url: String(grabResult.url)
        };
        root.entries = next;
    }

    function prune(validAddresses) {
        const keep = ({});
        const list = Array.isArray(validAddresses) ? validAddresses : [];
        for (let i = 0; i < list.length; ++i) {
            const key = root.normalizeKey(list[i]);
            if (key.length > 0)
                keep[key] = true;
        }
        const current = root.entries;
        const next = ({});
        let changed = false;
        const keys = Object.keys(current);
        for (let i = 0; i < keys.length; ++i) {
            const key = keys[i];
            if (keep[key])
                next[key] = current[key];
            else
                changed = true;
        }
        if (changed)
            root.entries = next;
    }

    // Returns true only when every sampled pixel is solid white (no visible
    // text, icons, or UI chrome). Sparse light-mode apps keep dark edge pixels
    // and therefore return false.
    function isUniformWhite(rgbaData) {
        if (!rgbaData || rgbaData.length < 4)
            return false;
        for (let i = 0; i < rgbaData.length; i += 4) {
            const minChannel = Math.min(rgbaData[i], rgbaData[i + 1], rgbaData[i + 2]);
            const alpha = rgbaData[i + 3];
            if (alpha < 240 || minChannel < 250)
                return false;
        }
        return true;
    }
}
