shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D leaf_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool use_atlas=true;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;VERTEX.x+=sin(TIME*1.3+wp.x*.6+wp.z*.45)*.04*clamp(VERTEX.y*.2,0.,1.);}
void fragment(){
 vec3 tint=COLOR.rgb;
 if(use_atlas){
  vec3 leaf=texture(leaf_atlas,UV).rgb;
  float mask=smoothstep(.04,.12,max(leaf.r,max(leaf.g,leaf.b)));
  ALPHA=mask;ALPHA_SCISSOR_THRESHOLD=.52;
  ALBEDO=leaf*mix(vec3(.76,.83,.67),vec3(1.18,1.21,1.0),tint.g);
 }else{ALBEDO=tint;}
 ROUGHNESS=.88;
}
