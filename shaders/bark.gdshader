shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform sampler2D bark_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec2 uv=vec2(atan(local.z,local.x)/6.2831853+.5,local.y*.5);
 vec3 bark=texture(bark_atlas,uv).rgb;
 ALBEDO=bark*.74;ROUGHNESS=.96;
}
