shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 cone_color : source_color = vec4(1.0, 0.87, 0.69, 1.0);
uniform float alpha_strength : hint_range(0.0, 1.0) = 0.16;
uniform float edge_power : hint_range(0.5, 6.0) = 2.2;
uniform float cone_length : hint_range(0.5, 40.0) = 14.0;
uniform float dust_speed : hint_range(0.0, 3.0) = 0.35;
uniform float dust_amount : hint_range(0.0, 1.0) = 0.25;

varying float v_length_t;
varying vec3 v_world_pos;

void vertex() {
	// CylinderMesh orientado ao longo de -Z no espaço local após rotação de +90 graus em X.
	// Mapeia a coordenada vertical original (Y entre -cone_length/2 e +cone_length/2) para [0..1].
	float normalized_y = clamp((VERTEX.y / max(cone_length, 0.001)) + 0.5, 0.0, 1.0);
	v_length_t = normalized_y;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fresnel = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), edge_power);
	float near_fade = smoothstep(1.0, 0.86, v_length_t);
	float far_fade = smoothstep(0.0, 0.72, v_length_t);
	float dust = (1.0 - dust_amount) + dust_amount * (
		0.5 + 0.5 * sin(v_world_pos.x * 2.4 + TIME * dust_speed) * cos(v_world_pos.z * 2.1 - TIME * dust_speed * 0.8)
	);

	ALBEDO = cone_color.rgb;
	ALPHA = clamp(alpha_strength * fresnel * near_fade * far_fade * dust, 0.0, 1.0);
}
