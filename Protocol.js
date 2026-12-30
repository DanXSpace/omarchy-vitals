.pragma library

function natural(n, limit) {
    return Number.isSafeInteger(n) && n >= 0 && n <= limit
}

function decode(line, incompatible) {
    if (typeof line !== "string" || line.length > 4096) return null
    let obj
    try { obj = JSON.parse(line) } catch (_) { return null }
    if (!obj || obj.v !== 1) {
        if (obj && natural(obj.v, 255) && incompatible) incompatible()
        return null
    }
    if ("top" in obj) {
        if (!Array.isArray(obj.top) || obj.top.length > 5) return null
        for (const row of obj.top) {
            if (!Array.isArray(row) || row.length !== 3 || typeof row[0] !== "string"
                || row[0].length > 64 || !natural(row[1], 4194304) || row[1] === 0
                || !natural(row[2], Number.MAX_SAFE_INTEGER)) return null
            row[0] = row[0].replace(/[\u0000-\u001f\u007f-\u009f\u2028-\u202e\u2066-\u2069]/g, " ")
        }
        return {top: obj.top}
    }
    if (!natural(obj.at, Number.MAX_SAFE_INTEGER) || typeof obj.estimated !== "boolean"
        || !Array.isArray(obj.alerts) || obj.alerts.length !== 5
        || !Array.isArray(obj.values) || obj.values.length !== 11) return null
    for (const level of obj.alerts)
        if (!natural(level, 2)) return null
    for (let i = 0; i < 11; ++i) {
        const n = obj.values[i]
        if (n !== null && !natural(n, i < 3 ? 100 : i < 5 ? 250 : Number.MAX_SAFE_INTEGER)) return null
    }
    return {at: obj.at, values: obj.values, estimated: obj.estimated, alerts: obj.alerts}
}

function plain(text) {
    return String(text).replace(/</g, "‹").replace(/>/g, "›")
}

function metrics(list) {
    const allowed = ["cpu", "memory", "gpu", "temp"]
    if (!Array.isArray(list)) return allowed
    const result = []
    for (const key of list.slice(0, 8))
        if (allowed.includes(key) && !result.includes(key)) result.push(key)
    return result.length ? result : ["cpu"]
}
