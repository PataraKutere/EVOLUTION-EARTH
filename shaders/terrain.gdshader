shader_type spatial;
render_mode diffuse_burley;
varying vec3 wp;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 float broad=noise(wp.xz*.19), detail=noise(wp.xz*7.), grit=noise(wp.xz*24.);
 float river=abs(wp.x-10.-7.*sin(wp.z*.042));
 vec3 grass=mix(vec3(.065,.12,.045),vec3(.21,.27,.10),broad);
 vec3 dirt=mix(vec3(.16,.105,.065),vec3(.32,.23,.145),detail);
 vec3 stone=mix(vec3(.26,.28,.23),vec3(.44,.43,.36),broad);
 float stones=noise(wp.xz*11.+vec2(8.));
 float slope=1.-abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).y);
 vec3 col=mix(grass,dirt,smoothstep(.52,.79,broad)+.08);
 col=mix(col,dirt,1.-smoothstep(4.,7.,river));
 col=mix(col,stone,smoothstep(.32,.68,slope));
 ALBEDO=col*(.74+.37*detail+.14*grit); ALBEDO=mix(ALBEDO,stone*.65,smoothstep(.82,.94,stones)*.5); ROUGHNESS=.96; SPECULAR=.13;
}
