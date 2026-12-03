shader_type spatial;
#include "displace.gdshaderinc"

uniform vec3 albedo : source_color = vec3(1.0);

void vertex() {
	VERTEX = displace_vertex(MODEL_MATRIX, VERTEX, false, 0);
}

void fragment(){
	ALBEDO = albedo;
}