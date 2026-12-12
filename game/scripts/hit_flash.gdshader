shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 impact_color : source_color = vec4(.95,.79,.48,1.0);
uniform float strength = 0.0;
void fragment() {
 float rim=pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),1.6);
 ALBEDO=impact_color.rgb;
 ALPHA=strength*(.12+.88*rim);
}
