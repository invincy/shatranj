shader_type spatial;
render_mode cull_disabled;
uniform sampler2D source_map : source_color, filter_linear_mipmap;
uniform vec4 source_tint : source_color = vec4(1.0);
uniform float surface_roughness = .8;
uniform float surface_metallic = .0;
void fragment() {
 vec4 paint=texture(source_map,UV)*source_tint;
 float green=max(0.0,paint.g-max(paint.r,paint.b*.94));
 float mask=smoothstep(.012,.085,green);
 vec3 royal=vec3(paint.r*.40+paint.b*.20,paint.g*.58,paint.g*1.48+paint.b*.22);
 ALBEDO=mix(paint.rgb,royal,mask);
 ROUGHNESS=surface_roughness;METALLIC=surface_metallic;
}
