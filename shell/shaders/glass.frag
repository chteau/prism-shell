#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 area;      // item size, px
    vec2 origin;    // item position on screen, px
    vec2 screenSize;
    float halfW;
    float h;
    float radius;
    float shoulder;
    float tint;
    float flip;     // 1 = hangs from the bottom edge
    float see;      // how much of the compositor's blur shows through
    vec4 rim1;
    vec4 rim2;
    vec4 rim3;
};
layout(binding = 1) uniform sampler2D wall;

// Notch fused to the top edge: concave shoulders, rounded bottom.
float sd(vec2 p) {
    p.x = abs(p.x);
    if (p.y < shoulder) {
        vec2 c = vec2(halfW + shoulder, shoulder);
        return p.x < c.x ? shoulder - length(p - c) : length(p - vec2(c.x, 0.0));
    }
    vec2 q = p - vec2(halfW - radius, h - radius);
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - radius;
}

vec3 wallAt(vec2 px) { return texture(wall, clamp(px / screenSize, 0.0, 1.0)).rgb; }

void main() {
    vec2 px = qt_TexCoord0 * area;
    vec2 p = vec2(px.x - area.x * 0.5, mix(px.y, area.y - px.y, flip));
    float d = sd(p);
    float shadow = d > 0.0 ? 0.38 * exp(-d / 5.0) * smoothstep(14.0, 6.0, d) : 0.0;
    float cover = clamp(0.5 - d, 0.0, 1.0);
    if (cover <= 0.0) { fragColor = vec4(0.0, 0.0, 0.0, shadow) * qt_Opacity; return; }

    vec2 e = vec2(1.0, 0.0);
    vec2 n = vec2(sd(p + e.xy) - sd(p - e.xy), sd(p + e.yx) - sd(p - e.yx));
    n /= max(length(n), 0.001);

    // Lens bezel: bends the background near the edge, a little more per colour channel.
    float bezel = min(26.0, h * 0.5);
    float lens = pow(clamp(1.0 + d / bezel, 0.0, 1.0), 2.5);
    vec2 at = origin + px, bend = -n * vec2(1.0, mix(1.0, -1.0, flip)) * lens * 70.0;
    vec3 col = vec3(wallAt(at + bend * 0.88).r, wallAt(at + bend).g, wallAt(at + bend * 1.12).b);

    col = mix(col * 1.25, vec3(0.043, 0.043, 0.070), tint * (1.0 - 0.45 * lens));

    float rim = smoothstep(-1.8, -0.4, d);
    float a = p.x / (halfW + shoulder) * 0.5 + 0.5;
    vec3 iris = mix(rim1.rgb, rim2.rgb, smoothstep(0.0, 0.5, a));
    iris = mix(iris, rim3.rgb, smoothstep(0.5, 1.0, a));
    col += iris * (rim * (0.35 + 0.45 * max(n.y, 0.0)) + lens * 0.07);

    float a2 = cover * (1.0 - see * (1.0 - lens) * (1.0 - rim));
    fragColor = vec4(col * a2, a2 + shadow * (1.0 - cover)) * qt_Opacity;
}
