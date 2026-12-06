// modified from: https://danielilett.com/2026-10-10-gdbasics-3-vertex-displacement/

uniform float wave_speed : hint_range(0.0f, 5.0f) = 0.5f;
uniform float wave_height : hint_range(0.0f, 0.5f) = 0.02f;
uniform float wave_scale : hint_range(0.0f, 10.0f) = 1.0f;

global uniform float sound_magnitude;
uniform vec3 sound_magnitude_intensity = vec3(1.f, 1.f, 1.f);
uniform bool displace_base = true;
uniform bool wave_displace_base = true;

vec3 displace_vertex(mat4 model_matrix, vec3 vertex, bool custom_displace, float displace)
{
    vec3 object_scale = vec3(
        length(model_matrix[0].xyz),
        length(model_matrix[1].xyz),
        length(model_matrix[2].xyz)
	);
    vec3 pos = vertex;
    float wave_displacement = sin((pos.x + pos.z) * wave_scale + (TIME + pos.x) * 2.0f * PI * wave_speed) * wave_height;
	wave_displacement *= wave_displace_base ? 1.f : clamp(pos.y, 0.f, 1.f);
    pos.xz += wave_displacement;
	

	vec3 sound_displacement = sound_magnitude_intensity * (custom_displace ? displace : sound_magnitude);
	sound_displacement *= displace_base ? 1.f : clamp(pos.y, 0.f, 1.f);
	pos.xyz += normalize(pos.xyz) * sound_displacement;
    
    return pos;
}
