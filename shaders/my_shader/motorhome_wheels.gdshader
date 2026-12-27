shader_type canvas_item;

uniform float wheel_angle = 0.0;
varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
}

vec3 wheel_sample(vec2 uv, vec2 center, vec2 radius) {
	vec2 hub = (uv - center) / radius;
	float distance = length(hub);
	if (distance >= 1.0) {
		return vec3(uv, 0.0);
	}
	float c = cos(wheel_angle);
	float s = sin(wheel_angle);
	vec2 rotated = mat2(vec2(c, -s), vec2(s, c)) * hub;
	return vec3(center + rotated * radius, 1.0 - smoothstep(0.83, 1.0, distance));
}

void fragment() {
	vec2 artwork_size = vec2(1536.0, 1024.0);
	vec4 car = texture(TEXTURE, UV);
	vec3 front = wheel_sample(UV, vec2(365.0, 891.0) / artwork_size, vec2(99.0, 107.0) / artwork_size);
	vec3 rear = wheel_sample(UV, vec2(1100.0, 853.0) / artwork_size, vec2(101.0, 109.0) / artwork_size);
	if (front.z > 0.0) {
		car = mix(car, texture(TEXTURE, front.xy), front.z);
	} else if (rear.z > 0.0) {
		car = mix(car, texture(TEXTURE, rear.xy), rear.z);
	}
	COLOR = car * sprite_tint;
}
