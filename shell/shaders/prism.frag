#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float turn;
    float drift;
    float light;
    float clear; // 1: see-through around the prism
};

// A glass prism traced per pixel: light bends in, bounces inside and leaves, once per colour.
const float R = 0.56, D = 0.44; // centre to side, half the depth
vec3 nrm(int i) { return i == 0 ? vec3(0, -1, 0) : i == 1 ? vec3(0.8660254, 0.5, 0) : i == 2 ? vec3(-0.8660254, 0.5, 0) : i == 3 ? vec3(0, 0, 1) : vec3(0, 0, -1); }
float off(int i) { return i < 3 ? R : D; }
mat3 rotY(float a) { float c = cos(a), s = sin(a); return mat3(c, 0, -s, 0, 1, 0, s, 0, c); }
mat3 rotX(float a) { float c = cos(a), s = sin(a); return mat3(1, 0, 0, 0, c, s, 0, -s, c); }

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return 0.55 * noise(p) + 0.3 * noise(p * 2.1 + 7.0) + 0.15 * noise(p * 4.3 + 3.0); }

// The room: long soft lamps on black, fixed while the prism turns.
vec3 room(vec3 d) {
    float a = atan(d.x, d.z);
    float key = exp(-pow((a - 0.9) * 5.0, 2.0)) * smoothstep(-0.5, 0.5, d.y);
    float rim = exp(-pow((a + 1.7) * 4.0, 2.0)) * smoothstep(-0.9, 0.1, d.y);
    float back = exp(-pow((abs(a) - 2.7) * 3.0, 2.0)) * 0.55;
    float top = smoothstep(0.55, 1.0, d.y) * 0.8;
    return vec3(1.0, 0.95, 0.98) * key * 1.7 + vec3(0.55, 0.75, 1.0) * rim * 1.2 + vec3(0.45, 0.35, 0.8) * back + vec3(0.75, 0.85, 1.0) * top + vec3(0.07, 0.07, 0.13);
}
// Colours of an opal's skin, from its thickness: pink, mauve, blue, teal.
vec3 film(float t) { return vec3(0.52, 0.5, 0.78) + vec3(0.42, 0.3, 0.2) * cos(6.2831853 * (t * vec3(1.0, 1.0, 0.7) + vec3(0.0, 0.42, 0.15))); }

// Way out of the prism from inside.
float leave(vec3 o, vec3 d, out int face) {
    float t = 1e9; face = 0;
    for (int i = 0; i < 5; i++) { float k = dot(nrm(i), d); if (k > 1e-5) { float h = (off(i) - dot(nrm(i), o)) / k; if (h < t) { t = h; face = i; } } }
    return t;
}
// How close a point of one face is to the next face: the polished edges.
float edge(vec3 p, int face) { float m = 1e9; for (int i = 0; i < 5; i++) if (i != face) m = min(m, off(i) - dot(nrm(i), p)); return m; }

vec4 trace(vec2 uv) {
    // Seen from slightly above.
    mat3 toObj = rotY(-turn) * rotX(-0.2), toRoom = transpose(toObj);
    vec3 o = toObj * vec3(0, 0, 5.2), d = toObj * normalize(vec3(uv * 1.36, -5.2));
    o.y += 0.18; // the middle of its height, not its centre of mass
    float near = -1e9, far = 1e9; int face = 0;
    for (int i = 0; i < 5; i++) {
        float k = dot(nrm(i), d), h = (off(i) - dot(nrm(i), o)) / k;
        if (k < 0.0) { if (h > near) { near = h; face = i; } } else far = min(far, h);
    }
    if (near > far) return vec4(0);
    vec3 p = o + d * near, n = nrm(face);
    float c = -dot(d, n), fres = 0.04 + 0.96 * pow(1.0 - c, 5.0);
    vec3 col = room(toRoom * reflect(d, n)) * fres;
    for (int ch = 0; ch < 3; ch++) {
        float ior = 1.45 + 0.045 * float(ch), left = 1.0, got = 0.0;
        vec3 q = p, r = refract(d, n, 1.0 / ior);
        for (int b = 0; b < 4; b++) {
            int f; float t = leave(q, r, f); q += r * t;
            got += left * 0.22 * exp(-edge(q, f) * 55.0); // the far edges, seen through the glass
            vec3 e = refract(r, -nrm(f), ior);
            if (dot(e, e) > 0.0) { got += left * 0.85 * room(toRoom * e)[ch]; left *= 0.22; }
            r = reflect(r, nrm(f)); left *= 0.92; q -= nrm(f) * 1e-4;
        }
        col[ch] += got * (1.0 - fres);
    }
    // Opal marbling on the skin.
    vec2 s = face < 3 ? vec2(p.z, dot(p, cross(n, vec3(0, 0, 1)))) : p.xy;
    vec2 w = vec2(cos(drift), sin(drift)) * 0.35;
    float m = fbm(s * 1.7 + w + 1.6 * fbm(s * 1.3 - w + float(face) * 5.0));
    vec3 hue = film(m * 3.2 + 0.5 * (1.0 - c));
    col = col * mix(vec3(1), hue * 1.5, 0.5) + hue * hue * (0.16 + 0.25 * pow(1.0 - c, 2.0)) * smoothstep(0.2, 0.7, m);
    float rim = edge(p, face);
    col += mix(vec3(0.9, 0.93, 1.0), hue, 0.45) * (0.75 * exp(-rim * 85.0) + 0.10 * exp(-rim * 14.0));
    return vec4(col, 1);
}

void main() {
    vec2 px = vec2(dFdx(qt_TexCoord0.x), dFdy(qt_TexCoord0.y));
    vec3 col = vec3(0); float seen = 0.0;
    for (int i = 0; i < 4; i++) {
        vec2 uv = (qt_TexCoord0 + px * (vec2(i & 1, i >> 1) - 0.5) * 0.5) * 2.0 - 1.0;
        vec4 hit = trace(vec2(uv.x, -uv.y)); vec3 c = hit.rgb; seen += hit.a * 0.25; col += c / (1.0 + 0.45 * c);
    }
    col = col * 0.25 * light;
    // Dark gradients show steps without a little grain.
    if (col.r + col.g + col.b > 0.0) col = max(col + (hash(gl_FragCoord.xy) - 0.5) / 255.0, 0.0);
    fragColor = vec4(col, max(1.0 - clear, seen)) * qt_Opacity;
}
