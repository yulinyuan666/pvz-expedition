shader_type canvas_item;
render_mode blend_add, unshaded;

uniform bool projectile = false;

void fragment() {
	vec2 uv = UV;
	float rhythm = 0.88 + 0.12 * sin(TIME * 4.0);
	float energy = 0.0;
	float violet = 0.0;
	if (projectile) {
		vec2 head = (uv - vec2(0.68, 0.50)) * vec2(106.0, 64.0);
		float distance_to_head = length(head);
		float rim = exp(-abs(distance_to_head - 14.5) * 0.64);
		energy = exp(-dot(head, head) / 340.0) * 0.50 + rim * 0.61;
		float taper = smoothstep(0.02, 0.53, uv.x) * (1.0 - smoothstep(0.64, 0.84, uv.x));
		float wave = sin(uv.x * 21.0 + TIME * 15.0) * 0.036;
		float ribbon = exp(-abs(uv.y - 0.50 - wave) * 27.0);
		float ripple = exp(-abs(uv.y - 0.53 + wave * 2.5) * 34.0);
		float sparks = 0.76 + 0.24 * sin(uv.x * 35.0 - TIME * 17.0);
		energy += taper * ribbon * sparks * 0.78;
		violet = ripple * taper * 0.53 + exp(-abs(distance_to_head - 18.0) * 0.55) * 0.16;
	} else {
		vec2 halo = (uv - vec2(0.50, 0.62)) * vec2(2.65, 2.2);
		energy = exp(-dot(halo, halo) * 3.9) * 0.47;
		violet = exp(-dot(halo, halo) * 2.2) * 0.23;
		for (int i = 0; i < 5; i++) {
			float index = float(i);
			float age = fract(TIME * (0.61 + 0.06 * index) + index * 0.27);
			float x = 0.32 + index * 0.085 + sin(age * 4.0 + index * 1.7) * 0.066;
			float y = 0.71 - age * 0.63;
			vec2 spark = abs((uv - vec2(x, y)) * vec2(80.0, 70.0));
			float star = exp(-(spark.x + spark.y) * 1.35);
			energy += star * sin(age * 3.14159) * 1.05;
		}
	}
	vec2 edge = smoothstep(vec2(0.0), vec2(0.13), uv) * (1.0 - smoothstep(vec2(0.87), vec2(1.0), uv));
	vec3 tint = mix(vec3(0.04, 0.76, 1.0), vec3(0.49, 0.18, 1.0), violet / max(0.01, energy + violet));
	COLOR = vec4(tint, min(1.0, (energy + violet) * rhythm) * edge.x * edge.y);
}
