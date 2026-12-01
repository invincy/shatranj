shader_type spatial;
uniform vec4 stone_color : source_color;
varying vec3 world_position;
void vertex() { world_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
 vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
 vec2 cell=floor(world_position.xz+4.0);
 float seed=hash(cell);
 vec2 p=UV;
 if(seed>.5) p=p.yx;
 if(seed>.75) p.x=1.0-p.x;
 float edge=min(min(UV.x,1.0-UV.x),min(UV.y,1.0-UV.y));
 float grain=hash(floor(world_position.xz*210.0));
 float vein=pow(abs(sin(p.x*14.0+sin(p.y*8.0+seed*6.0)*1.8)),18.0);
 float line=.22+seed*.43+p.y*.16+(noise(vec2(p.y*19.0,seed*17.0))-.5)*.09;
 float width=max(fwidth(p.x)*.65,.0035);
 float crack=(1.0-smoothstep(.001,width+.002,abs(p.x-line)))*(1.0-smoothstep(.40,.89,p.y))*step(.20,seed);
 float branch=(1.0-smoothstep(.001,width+.001,abs(p.x-(line+(p.y-.18)*.8))))*(1.0-smoothstep(.18,.34,p.y))*smoothstep(.09,.14,p.y)*step(.67,seed);
 float accent=(1.0-smoothstep(.002,.006,abs(edge-.037)))*.065;
 float wear=(1.0-smoothstep(.01,.045,edge))*(.045+grain*.05);
 float mottling=noise(world_position.xz*7.0);
 float pits=smoothstep(.78,.93,noise(world_position.xz*85.0));
 vec3 base=stone_color.rgb*(.83+seed*.08+mottling*.20-vein*.025-pits*.07+(grain-.5)*.02);
 ALBEDO=mix(base,vec3(.43,.34,.21),accent)+vec3(wear);
 ALBEDO*=1.0-max(crack,branch)*.36;
 METALLIC=.0;
 ROUGHNESS=.96;
}
