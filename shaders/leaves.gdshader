shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; VERTEX.x+=sin(TIME*1.25+wp.z*.42)*.035*clamp(VERTEX.y,0.,3.); }
void fragment(){
 float edge=sin(wp.x*19.+wp.z*13.)*sin(wp.y*23.);
 ALBEDO=COLOR.rgb*(.79+.23*edge);ROUGHNESS=.88;SPECULAR=.15;
}
