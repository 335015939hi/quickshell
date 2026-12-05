pragma Singleton

import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var _values: ({})
    property bool _loaded: false

    FileView {
        id: file

        path: Quickshell.statePath("config.json")
        blockLoading: true
        atomicWrites: true

        onSaveFailed: error => {
            console.error("Config: failed to save:", error);
        }
    }

    function _load() {
        if (_loaded)
            return;
        let raw = file.text();

        if (raw.trim() === "") {
            _values = ({});
            _loaded = true;
            return;
        }

        try {
            let parsed = JSON.parse(raw);

            if (parsed === null || typeof parsed !== "object" || Array.isArray(parsed))
                throw new Error("Config must be a JSON object");

            let values = Object.create(null);

            for (let key in parsed) {
                let value = parsed[key];
                let type = typeof value;

                if (type === "string" || type === "boolean" || (type === "number" && Number.isInteger(value))) {
                    values[key] = value;
                } else {
                    console.warn("Config: unsupported value for key:", key);
                }
            }

            _values = values;
        } catch (e) {
            console.error("Config: failed to parse:", e);
            _values = ({});
        }

        _loaded = true;
    }

    function read(key) {
        _load();
        return _values[key];
    }

    function write(key, value) {
        if (typeof key !== "string" || key.length === 0) {
            console.warn("Config: invalid key");
            return false;
        }

        let type = typeof value;

        if (type !== "string" && type !== "boolean" && !(type === "number" && Number.isInteger(value))) {
            console.warn("Config: unsupported value type for:", key);
            return false;
        }

        _load();

        let values = Object.assign(Object.create(null), _values);
        values[key] = value;

        _values = values;

        file.setText(JSON.stringify(values, null, 4));
        return true;
    }
}
