shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec4 outline_color : source_color = vec4(0.025, 0.03, 0.04, 1.0);
uniform float width = 0.009;
void vertex() { VERTEX += NORMAL * width; }
void fragment() { ALBEDO = outline_color.rgb; }
