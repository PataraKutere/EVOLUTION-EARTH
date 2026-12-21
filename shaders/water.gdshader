shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;VERTEX.y+=sin(wp.z*1.2+TIME*1.8)*.018+sin(wp.x*2.5+TIME*.8)*.012;}
void fragment(){
 float phase1=wp.x*3.3+wp.z*2.2-TIME*1.9;
 float phase2=wp.x*9.2-wp.z*4.4+TIME*2.3;
 float phase3=wp.z*13.+wp.x*2.7-TIME*2.9;
 vec3 wn=normalize(vec3(cos(phase1)*.095+cos(phase2)*.035,1.,sin(phase1)*.07+cos(phase3)*.028));
 NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.)).xyz);
 float fresnel=pow(1.-max(0.,dot(NORMAL,normalize(VIEW))),3.8);
 float shore=abs(wp.x-10.-7.*sin(wp.z*.042));
 float shallows=smoothstep(1.7,3.8,shore);
 float foam=smoothstep(3.25,3.85,shore+sin(phase2)*.15)*(.17+.19*smoothstep(.4,.8,sin(phase3)));
 vec3 deep=vec3(.032,.14,.125);vec3 shallow=vec3(.21,.32,.22);
 ALBEDO=mix(mix(deep,shallow,shallows),vec3(.34,.49,.54),fresnel*.73);
 ALBEDO=mix(ALBEDO,vec3(.57,.65,.54),foam);
 ROUGHNESS=mix(.15,.32,shallows);SPECULAR=.67;METALLIC=.02;
}
