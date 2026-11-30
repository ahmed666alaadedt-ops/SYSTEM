shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Regional 1 km water LOD: animated world-space ripples and restrained Fresnel
// highlights. Close-range Baghdad water keeps its existing dedicated material.
uniform vec4 deep_water_color : source_color = vec4(0.012, 0.105, 0.16, 0.94);
uniform vec4 shallow_water_color : source_color = vec4(0.025, 0.30, 0.39, 0.92);
uniform float wave_scale = 0.035;
uniform float wave_speed = 0.62;
uniform float fresnel_power = 3.4;

varying vec3 water_world_position;

void vertex() {
    water_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    float wave_a = sin(water_world_position.x * wave_scale
        + water_world_position.z * 0.017 + TIME * wave_speed);
    float wave_b = cos(water_world_position.z * wave_scale * 1.19
        - water_world_position.x * 0.013 - TIME * wave_speed * 0.79);
    float ripple = wave_a * 0.58 + wave_b * 0.42;
    float glint = smoothstep(0.52, 0.94, ripple);

    vec3 perturbed_normal = normalize(NORMAL + vec3(wave_a * 0.075, 0.0, wave_b * 0.075));
    float fresnel = pow(
        1.0 - clamp(dot(perturbed_normal, normalize(VIEW)), 0.0, 1.0),
        fresnel_power
    );
    float water_mix = clamp(0.42 + ripple * 0.16 + fresnel * 0.30, 0.0, 1.0);

    ALBEDO = mix(deep_water_color.rgb, shallow_water_color.rgb, water_mix);
    METALLIC = 0.18;
    ROUGHNESS = mix(0.26, 0.11, fresnel);
    SPECULAR = 0.82;
    ALPHA = mix(deep_water_color.a, shallow_water_color.a, fresnel * 0.4);
    EMISSION = shallow_water_color.rgb * (0.008 + glint * 0.035);
}
