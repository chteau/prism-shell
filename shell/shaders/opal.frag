#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
};

// Milky patches of colour that melt into each other, only just there.
float blob(vec2 uv, vec2 at, float w) { vec2 d = (uv - at) / vec2(w, 1.3); return exp(-3.0 * dot(d, d)); }
void main() {
    vec2 uv = qt_TexCoord0;
    vec3 cyan = vec3(0.54, 0.86, 0.92), mint = vec3(0.65, 0.94, 0.82), peach = vec3(1.0, 0.79, 0.64);
    vec3 pink = vec3(0.96, 0.76, 0.91), mauve = vec3(0.80, 0.65, 0.97), blue = vec3(0.54, 0.71, 0.98);
    vec4 sum = vec4(0.0);
    #define PATCH(c, x, y, w) { float b = blob(uv, vec2(x, y), w); sum += vec4(c * b, b); }
    PATCH(cyan, 0.06, 0.0, 0.26) PATCH(pink, 0.25, 1.0, 0.24) PATCH(mint, 0.42, 0.0, 0.23)
    PATCH(mauve, 0.58, 1.0, 0.24) PATCH(peach, 0.75, 0.0, 0.22) PATCH(blue, 0.93, 0.9, 0.25)
    vec3 hue = sum.rgb / max(sum.a, 0.001);
    float a = 0.06 * min(sum.a, 1.0);
    fragColor = vec4(hue * a, a) * qt_Opacity;
}
