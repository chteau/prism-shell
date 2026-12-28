#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float now;
    vec2 size;
    // Sixteen drops, one per column: x, y, when it fell, strength.
    mat4 a; mat4 b; mat4 c; mat4 d;
};
layout(binding = 1) uniform sampler2D source;

const float LIFE = 1.8;
vec2 push = vec2(0.0);
void drop(vec4 p, vec2 at) {
    float age = now - p.z;
    if (p.w <= 0.0 || age < 0.0 || age > LIFE) return;
    vec2 away = at - p.xy;
    float dist = length(away), behind = dist - 230.0 * age, width = 26.0 + 34.0 * age;
    if (abs(behind) > 3.0 * width) return;
    float fade = 1.0 - age / LIFE;
    float wave = sin(behind * 0.075) * exp(-behind * behind / (width * width)) * fade * fade * smoothstep(0.0, 0.12, age);
    push += away / max(dist, 1.0) * wave * p.w;
}
void main() {
    vec2 at = qt_TexCoord0 * size;
    for (int i = 0; i < 4; i++) { drop(a[i], at); drop(b[i], at); drop(c[i], at); drop(d[i], at); }
    push *= min(1.0, 16.0 / max(length(push), 0.001)); // many drops together stay water, not noise
    // Each colour bends by its own amount, as in a prism.
    vec2 uv = push / size;
    vec3 colour = vec3(texture(source, qt_TexCoord0 - uv * 0.55).r, texture(source, qt_TexCoord0 - uv).g, texture(source, qt_TexCoord0 - uv * 1.5).b);
    // The crests catch a little light, tinted by the way they face.
    float crest = length(push) / 16.0, turn = atan(push.y, push.x);
    vec3 light = 0.72 + 0.28 * cos(turn + vec3(0.0, 2.1, 4.2));
    fragColor = vec4(colour + light * crest * crest * 0.16, 1.0) * qt_Opacity;
}
