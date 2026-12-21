shader_type spatial;
render_mode diffuse_burley, specular_disabled;
varying vec3 wp;
uniform bool use_texture=false;
uniform sampler2D ground_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ground_roughness : filter_linear_mipmap, repeat_enable;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 pos=wp.xz;
 float patch=.5+.5*sin(pos.x*.31+sin(pos.y*.21)*2.)*cos(pos.y*.24);
 float shore=abs(pos.x-10.-7.*sin(pos.y*.042));
 float moss=smoothstep(.25,.72,patch)*smoothstep(3.8,8.,shore);
 vec3 world_normal=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec3 col=mix(vec3(.18,.135,.083),vec3(.17,.25,.083),moss);
 ROUGHNESS=.91;
 if(use_texture){
  vec2 uv=pos*.49;
  vec3 photo=texture(ground_albedo,uv).rgb;
  vec3 macro_tex=texture(ground_albedo,pos*.092+vec2(.31,.58)).rgb;
  col=mix(photo,photo*vec3(.65,1.04,.49),moss*.82)*mix(.78,1.15,macro_tex.g);
  // Detail normal only around the camera, where individual grains are perceptible.
  if(length(VERTEX)<26.){
   vec3 n=texture(ground_normal,uv).rgb*2.-1.;
   vec3 tangent=normalize(vec3(1.,0.,0.)-world_normal*world_normal.x);
   vec3 bitangent=cross(world_normal,tangent);
   NORMAL=normalize((VIEW_MATRIX*vec4(normalize(tangent*n.x*.55+bitangent*n.y*.55+world_normal*max(.25,n.z)),0.)).xyz);
  }
 }
 ALBEDO=col;
}
