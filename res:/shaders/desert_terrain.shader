shader_type spatial;
render_mode blend_mix, depth_draw, cull_disabled;

uniform sampler2D noise_texture : hint_noise;
uniform float strength : hint_range(0, 1) = 0.5;

void vertex() {
    VERTEX = global_position;
}

void fragment() {
    vec3 noise_color = texture(noise_texture, global_position.xy * 0.15).rgb;
    // Desert colors: sand, dust variations
    vec3 base_color = mix(vec3(0.95, 0.9, 0.8), vec3(0.7, 0.6, 0.5), strength);
    // Add some random variation
    float random_val = texture(noise_texture, global_position.xy * 0.2 + 10.0).r;
    vec3 final_color = mix(base_color, vec3(0.8, 0.7, 0.6), random_val * 0.3);
    
    ALBEDO = final_color;
    NORMAL = normalize(NORMAL + normalize(texture(noise_texture, global_position.xy * 0.2 + 5.0).rgb * 2.0 - 1.0) * 0.15);
}
