shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec4 warm : source_color = vec4(1.0,.32,.05,1.0);
uniform float phase = 0.0;
void vertex() {
 float height=UV.y;
 VERTEX.x+=sin(TIME*5.0+phase+height*3.5)*.07*height*height;
 VERTEX.z+=cos(TIME*4.3+phase+height*2.1)*.06*height*height;
 VERTEX.y*=1.0+sin(TIME*7.0+phase)*.07;
}
void fragment() {
 vec3 core=mix(vec3(1.0,.85,.34),warm.rgb,smoothstep(.15,.92,UV.y));
 ALBEDO=core;EMISSION=core*.45;
}
