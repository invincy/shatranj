shader_type spatial;
uniform vec4 tint : source_color = vec4(0.4, 0.3, 0.2, 1.0);
uniform vec4 accent : source_color = vec4(0.5, 0.3, 0.25, 1.0);
uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float detail_scale = 8.0;
uniform float roughness_amount = 0.8;
uniform float metal_amount = 0.0;
uniform float normal_strength = 0.4;
uniform float mottle_amount = 0.0;
uniform float skin_paint_amount = 0.0;
uniform float animal_paint_amount = 0.0;
uniform float armour_paint_amount = 0.0;
uniform float royal_weave = 0.0;
varying vec3 garment_position;
void vertex() { garment_position=VERTEX; }
void fragment() {
    vec2 uv = UV * detail_scale;
    vec3 detail = texture(detail_map, uv).rgb;
    vec3 base = mix(tint.rgb, accent.rgb, detail.b * mottle_amount);
    base *= mix(vec3(1.0), COLOR.rgb, skin_paint_amount);
    base *= mix(vec3(1.0), COLOR.rgb, animal_paint_amount);
    base *= mix(vec3(1.0), COLOR.rgb, armour_paint_amount);
    ALBEDO = base * mix(0.83, 1.08, detail.r);
    // Fine gold lozenges on royal silk, only enabled on royal cloth materials.
    vec2 weave=fract(garment_position.xy*22.0)-.5;
    float diamond=abs(weave.x)+abs(weave.y);
    float thread=(1.0-smoothstep(.025,.065,abs(diamond-.31)))*royal_weave;
    ALBEDO=mix(ALBEDO,vec3(.44,.30,.12),thread*.55);
    // Skin paint alpha stores oil/roughness variation; it never drives transparency.
    ROUGHNESS = clamp(roughness_amount + (detail.g - 0.5) * 0.20 + (COLOR.a - 0.5) * 0.28 * skin_paint_amount, 0.10, 1.0);
    METALLIC = metal_amount;
    NORMAL_MAP = texture(normal_map, uv).rgb;
    NORMAL_MAP_DEPTH = normal_strength;
}
