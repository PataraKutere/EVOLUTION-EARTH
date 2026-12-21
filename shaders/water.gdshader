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
 float glint=pow(max(0.,a),8.);
 ALBEDO=mix(vec3(.055,.19,.18),vec3(.22,.40,.34),.35+b*.22)+glint*.1;
 ROUGHNESS=.23; METALLIC=.15;
}
