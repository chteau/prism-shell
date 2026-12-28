// The glass behind an icon Prism has no drawing for, worked out once per icon from its pixels.
.pragma library
var known = {}
function tile(px) {
    let x = 0, y = 0, solid = 0
    for (let i = 0; i < px.length; i += 4) {
        if (px[i + 3] < 128) continue
        const r = px[i] / 255, g = px[i + 1] / 255, b = px[i + 2] / 255
        solid++; x += r - (g + b) / 2; y += (g - b) * 0.866
    }
    // Grey icons, and thin shapes that would vanish on glass of their own colour, get neutral glass.
    if (solid * 4 < px.length * 0.45 || Math.hypot(x, y) / solid < 0.07) return "prism-tile"
    return "prism-tile-" + Math.round((Math.atan2(y, x) * 180 / Math.PI + 360) % 360 / 15) % 24 * 15
}
