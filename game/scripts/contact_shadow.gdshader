shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
 float radius=length((UV-vec2(.5))*2.0);
 ALBEDO=vec3(.015,.018,.025);
 ALPHA=(1.0-smoothstep(.25,1.0,radius))*.38;
}
