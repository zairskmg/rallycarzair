shader_type spatial;
render_mode blend_mix, depth_draw, cull_disabled;

uniform sampler2D noise_texture : hint_noise;
uniform float strength : hint_range(0, 1) = 0.5;

void vertex() {
    VERTEX = global_position;
}

void fragment() {
    vec3 noise_color = texture(noise_texture, global_position.xy * 0.1).rgb;
    vec3 base_color = mix(noise_color, vec3(0.2, 0.5, 0.3), strength);
    float height = global_position.y;
    vec3 final_color = mix(base_color, vec3(0.1, 0.4, 0.2), height * 0.01);
    
    ALBEDO = final_color;
    NORMAL = normalize(NORMAL + normalize(texture(noise_texture, global_position.xy * 0.1).rgb * 2.0 - 1.0) * 0.1);
}
