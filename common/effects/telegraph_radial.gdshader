
shader_type spatial;

uniform float strength : hint_range(0, 100) = 1.0;
uniform sampler2D gradient_texture;

uniform int ring_count = 8;
uniform float alphas[8];

uniform float ring_width : hint_range(0.001, 0.5) = 0.05;

uniform float start_radius : hint_range(0,1) = 0.0;

void vertex() {

}

void fragment() {
	float dist = distance(UV, vec2(0.5, 0.5)) * 2.0;

	float ring_mask =  0.0;

	for (int i = 0; i < ring_count; i++) {
	    float radius =  clamp(alphas[i] * (1.0 - start_radius), 0.0, (1.0 - start_radius)) + start_radius - (ring_width);

	    if (radius > start_radius - ring_width) {

	        if (dist > radius - ring_width && dist < radius + ring_width) {
	            ring_mask = 1.0;
	            break;
	        }
	    }
	}
	
	if (ring_mask == 0.0 && dist <= 1.0 && dist >= 0.95)
	{
		ALPHA = 0.5;
		ALBEDO = vec3(0.5);
	}
	else
	{
		ALPHA = ring_mask * clamp(dist, 0.0, 1.0);
		ALBEDO = vec3(0.0);
		EMISSION = normalize(texture(gradient_texture, vec2(dist, 0.5)).rgb) * strength;
	}
}