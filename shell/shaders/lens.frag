#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 area;
    vec2 at;
    float zoom;
    float size;
};
layout(binding = 1) uniform sampler2D source;

vec3 pick(vec2 p) { return texture(source, clamp(p / area, 0.0, 1.0)).rgb; }
void main() {
    vec2 d = (qt_TexCoord0 - 0.5) * size; float R = size * 0.5 - 8.0, r = length(d), k = r / R;
    float in_ = 1.0 - smoothstep(R - 0.8, R + 0.8, r);
    // Flat in the middle, bent hard at the rim, where the colours part.
    float bend = pow(clamp(k, 0.0, 1.0), 7.0);
    vec2 n = r > 0.0 ? d / r : vec2(0.0), p = at + d / zoom;
    vec3 col = vec3(pick(p - n * bend * 60.0).r, pick(p - n * bend * 66.0).g, pick(p - n * bend * 72.0).b);
    // The pixel being read.
    vec2 cell = abs(floor(at) + 0.5 - p) * zoom; float edge = max(cell.x, cell.y), half_ = zoom * 0.5;
    if (zoom > 3.0) col = mix(col, vec3(1.0) - step(0.5, dot(col, vec3(0.33))), 0.85 * (smoothstep(half_ - 0.2, half_ + 0.4, edge) - smoothstep(half_ + 1.2, half_ + 1.8, edge)));
    float a = atan(d.y, d.x);
    vec3 opal = vec3(0.72, 0.72, 0.92) + vec3(0.25, 0.18, 0.08) * cos(a * 2.0 + vec3(0.0, 2.4, 4.4));
    col += opal * (0.55 * smoothstep(0.965, 0.995, k) + 0.10 * smoothstep(0.80, 1.0, k));
    col += 0.22 * smoothstep(0.55, 1.0, dot(n, normalize(vec2(-0.6, -0.8)))) * smoothstep(0.78, 0.97, k);
    float shade = (1.0 - in_) * exp(-max(r - R, 0.0) * 0.35) * 0.45;
    fragColor = vec4(col * in_, in_ + shade) * qt_Opacity;
}
