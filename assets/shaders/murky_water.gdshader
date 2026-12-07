shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 shallow_color : source_color = vec4(0.18, 0.25, 0.20, 0.86);
uniform vec4 deep_color : source_color = vec4(0.08, 0.13, 0.11, 0.94);
uniform float wave_speed : hint_range(0.1, 4.0) = 1.1;
uniform float wave_height : hint_range(0.0, 0.25) = 0.035;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.22;

varying vec3 v_world_pos;

void vertex() {
	vec3 world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ripple = sin(world_p.x * 1.8 + TIME * wave_speed) * cos(world_p.z * 1.5 - TIME * wave_speed * 0.8);
	VERTEX.y += ripple * wave_height;
	v_world_pos = world_p;
}

void fragment() {
	float swirl = 0.5 + 0.5 * sin(v_world_pos.x * 2.4 + TIME * wave_speed * 0.7 + cos(v_world_pos.z * 2.1 - TIME * 0.6));
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, swirl);
	float alpha = mix(deep_color.a, shallow_color.a, swirl);

	ALBEDO = col;
	ROUGHNESS = roughness_val;
	METALLIC = 0.05;
	ALPHA = alpha;
}
