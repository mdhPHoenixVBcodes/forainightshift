shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
    p = fract(p * vec2(127.1, 311.7));
    p += dot(p, p + 34.5);
    return fract(p.x * p.y);
}

void fragment() {
    vec2 uv = UV;
    float band = step(0.94, fract(uv.y * 68.0 + TIME * 0.7));
    float noise_value = hash21(floor(uv * vec2(260.0, 150.0)) + floor(TIME * 22.0));
    float slice = hash21(vec2(floor(uv.y * 35.0), floor(TIME * 15.0)));
    float alpha = intensity * (0.08 + noise_value * 0.18 + band * 0.20);
    float horizontal = step(0.985, slice + band * 0.02) * intensity;
    COLOR = vec4(vec3(noise_value + horizontal), alpha);
}
