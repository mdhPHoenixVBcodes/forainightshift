shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D screen_texture : source_color;
uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.08;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

void fragment() {
    vec2 uv = UV;
    float row = floor(uv.y * 90.0);
    float noise = hash21(vec2(row, floor(TIME * 18.0)));
    float offset = (noise - 0.5) * 0.035 * glitch_intensity;
    uv.x = clamp(uv.x + offset, 0.0, 1.0);
    vec3 feed = texture(screen_texture, uv).rgb;
    float static_noise = hash21(floor(UV * vec2(420.0, 240.0)) + floor(TIME * 24.0));
    float scanline = step(0.985, fract(UV.y * 120.0 + TIME * 0.22));
    feed = mix(feed, vec3(static_noise), glitch_intensity * 0.24);
    feed += scanline * glitch_intensity * 0.14;
    ALBEDO = feed;
}
