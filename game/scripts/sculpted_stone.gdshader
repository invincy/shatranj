shader_type spatial;
uniform vec4 tint : source_color = vec4(0.65, 0.53, 0.36, 1.0);
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness_map : filter_linear_mipmap, repeat_enable;
uniform float metallic_amount = 0.0;
uniform float relief_strength = 0.45;
void fragment() {
    vec2 detail_uv = UV * 2.0;
    float grit = texture(grain, detail_uv).r;
    ALBEDO = tint.rgb * mix(0.76, 1.10, grit);
    NORMAL_MAP = texture(relief, detail_uv).rgb;
    NORMAL_MAP_DEPTH = relief_strength;
    ROUGHNESS = clamp(texture(roughness_map, detail_uv).r, 0.66, 0.96);
    METALLIC = metallic_amount;
}
