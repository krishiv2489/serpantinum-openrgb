import QtQuick

// Hardware records contain only the device and layout fingerprints, mode and
// colours. Never replay a command line or a device index from saved settings.
QtObject {
    id: store
    required property var plugin
    readonly property var names: read("deviceNames", 64)
    readonly property var scenes: read("scenes", 12)
    readonly property var history: read("deviceLighting", 16)
    function read(key, limit) {
        const rows = plugin ? plugin.setting(key, []) : [];
        return Array.isArray(rows) ? rows.filter(r => r && typeof r === "object").slice(0,limit) : [];
    }
    function validName(value) {
        return typeof value === "string" && value.trim().length > 0 &&
            value.length <= 32 && !/[<>\x00-\x1f]/.test(value);
    }
    function nameOf(device) {
        const item = names.find(n => n.id === device.id);
        return item && validName(item.name) ? item.name : device.name;
    }
    function favourite(id) {
        return names.some(n => n.id === id && n.star === true);
    }
    function label(device) {
        return (favourite(device.id) ? "★ " : "") + nameOf(device);
    }
    function rename(id, text, star) {
        const name = text.trim();
        if (!id || (name && !validName(name))) return false;
        const next = names.filter(item => item.id !== id);
        if (star || name) next.push({id:id, name:name, star:star});
        if (next.length > 64) return false;
        plugin.setSetting("deviceNames", next);
        return true;
    }
    function validRecord(r) {
        return r && typeof r === "object" && Object.keys(r).length === 4 &&
            typeof r.id === "string" && /^[a-f0-9]{64}$/.test(r.id) &&
            typeof r.layout === "string" && /^[a-f0-9]{64}$/.test(r.layout) &&
            typeof r.mode === "string" && /^mode-\d{1,6}-[a-f0-9]{16}$/.test(r.mode) &&
            typeof r.rgb === "string" && r.rgb.length <= 3072 && r.rgb.length % 6 === 0 &&
            /^[a-f0-9]*$/i.test(r.rgb);
    }
    function validScene(records) {
        return Array.isArray(records) && records.length > 0 && records.length <= 16 &&
            records.every((r,i) => validRecord(r) && records.findIndex(v => v && v.id === r.id) === i);
    }
    function remember(records, remove) {
        const keep = history.filter(r => validRecord(r) && !remove.includes(r.id)
            && !records.some(next => next.id === r.id));
        plugin.setSetting("deviceLighting", keep.concat(records.filter(validRecord)).slice(-16));
    }
    function save(name, records) {
        if (!validName(name) || !validScene(records)) return false;
        const rest = scenes.filter(s => s.name !== name.trim());
        if (rest.length >= 12) return false;
        plugin.setSetting("scenes", rest.concat([{name:name.trim(), records:records}]));
        return true;
    }
    function remove(index) {
        plugin.setSetting("scenes", scenes.filter((s,i) => i !== index));
    }
    function encode(index) {
        const scene = scenes[index];
        if (!scene || !validScene(scene.records)) return "";
        return JSON.stringify({version:1, name:scene.name, records:scene.records});
    }
    function decode(text) {
        if (!text || text.length > 60000) return false;
        try {
            const data = JSON.parse(text);
            if (!data || data.version !== 1 || !validName(data.name) ||
                    scenes.some(s => s.name === data.name.trim())) return false;
            return save(data.name, data.records);
        } catch (_) { return false; }
    }
}
