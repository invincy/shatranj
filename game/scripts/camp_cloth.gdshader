shader_type spatial;
render_mode cull_disabled;
uniform vec4 cloth_color : source_color = vec4(.3,.04,.04,1);
uniform bool banner = false;
uniform float wind = 0.0;
void vertex(){ VERTEX.z += sin(TIME*1.4+UV.x*5.0+UV.y*3.0)*wind*UV.y; }
void fragment(){
 float weave=sin(UV.x*160.0)*sin(UV.y*160.0)*.018;
 vec3 color=cloth_color.rgb*(.94+weave);
 if(banner){
  float border=step(UV.x,.065)+step(.935,UV.x)+step(.94,UV.y);
  vec2 p=(UV-vec2(.5,.43))*vec2(1.0,1.5);
  float a=atan(p.y,p.x); float r=length(p);
  float sun=1.0-smoothstep(.12,.14,r);
  float rays=(1.0-smoothstep(.21,.23,r))*step(.16,r)*step(.65,cos(a*12.0));
  color=mix(color,vec3(.65,.40,.12),clamp(border+sun+rays,0.0,1.0));
 }
 ALBEDO=color; ROUGHNESS=.93;
}
