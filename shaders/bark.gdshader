shader_type spatial;
render_mode diffuse_burley;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
 float ridges=sin(pos.x*67.+sin(pos.y*7.)*2.)*sin(pos.z*51.+sin(pos.y*3.));
 float grain=sin(pos.y*43.+ridges*3.);
 ALBEDO=mix(vec3(.09,.054,.034),vec3(.29,.19,.115),.52+ridges*.28+grain*.12);
 ROUGHNESS=.97;SPECULAR=.13;
}
