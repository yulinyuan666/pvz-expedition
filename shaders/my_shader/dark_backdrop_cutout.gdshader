shader_type canvas_item;

varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
}

void fragment() {
	vec4 pigment = texture(TEXTURE, UV);
	float brightness = max(max(pigment.r, pigment.g), pigment.b);
	pigment.a *= smoothstep(0.012, 0.038, brightness);
	COLOR = pigment * sprite_tint;
}
