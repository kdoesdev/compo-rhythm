// modified from: https://danielilett.com/2026-10-10-gdbasics-3-vertex-displacement/

uniform float wave_speed : hint_range(0.0f, 5.0f) = 0.5f;
uniform float wave_height : hint_range(0.0f, 0.5f) = 0.02f;
uniform float wave_scale : hint_range(0.0f, 10.0f) = 1.0f;

global uniform float sound_magnitude;

vec3 displace_vertex(mat4 model_matrix, vec3 vertex, bool custom_displace, float displace)
{
    vec3 object_scale = vec3(
        length(model_matrix[0].xyz),
        length(model_matrix[1].xyz),
        length(model_matrix[2].xyz)
	);
    vec3 pos = vertex;
    float displacement = sin((pos.x + pos.z) * wave_scale + TIME * 2.0f * PI * wave_speed) * wave_height;
    pos.xz += displacement / object_scale.xz;
	
	if (pos.y > 0.f)
	{
		if (custom_displace)
		{
			pos.y += displace / object_scale.y * pos.y * 10.f;
		}
		else
		{
			pos.y += sound_magnitude / object_scale.y * pos.y * 10.f;
		}
	}
    
    return pos;
}
