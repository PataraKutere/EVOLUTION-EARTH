shader_type spatial;
render_mode cull_disabled;
varying vec3 wp;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 VERTEX.y+=sin(wp.z*1.1+TIME*1.7)*.025+sin(wp.x*1.8+TIME)*.02;
}
void fragment(){
 float a=sin(wp.z*3.2+wp.x*1.5-TIME*1.9)*sin(wp.x*2.2-wp.z*.8+TIME);
 float b=sin(wp.z*1.4+TIME*.9);
 float glint=pow(max(0.,a),12.);
 float shore=abs(wp.x-10.-7.*sin(wp.z*.042));
 float foam=smoothstep(2.95,3.7,shore+sin(wp.z*5.+TIME)*.13)*.4;
 float fresnel=pow(1.-max(0.,dot(normalize(NORMAL),normalize(VIEW))),4.);
 ALBEDO=mix(vec3(.018,.075,.065),vec3(.16,.29,.25),.38+b*.16)+glint*.07;
 ALBEDO=mix(ALBEDO,vec3(.37,.49,.43),foam+fresnel*.22);
 NORMAL=normalize(NORMAL+vec3(a*.08,0.,b*.06)); ROUGHNESS=.19; SPECULAR=.6; METALLIC=.03;
}
