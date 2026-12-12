shader_type spatial;
render_mode cull_disabled;
uniform sampler2D source_map : source_color, filter_linear_mipmap;
uniform vec4 source_tint : source_color = vec4(1.0);
uniform float surface_roughness = .8;
uniform float surface_metallic = .0;
void fragment() {
 vec4 paint=texture(source_map,UV)*source_tint;
 float green=max(0.0,paint.g-max(paint.r,paint.b*.94));
 // Use relative chroma: dark/desaturated green cloth was falling below
 // the old absolute threshold and staying olive under the camp lights.
 float chroma=green/max(.025,max(paint.r,max(paint.g,paint.b)));
 float mask=smoothstep(.025,.18,chroma);
 float blue_value=paint.g+.14*sqrt(max(0.0,paint.g))*(1.0-paint.g);
 vec3 royal=vec3(blue_value*.24,blue_value*.48,blue_value*1.55);
 ALBEDO=mix(paint.rgb,royal,mask);
 ROUGHNESS=surface_roughness;METALLIC=surface_metallic;
}
