shader_type canvas_item;

// Lays the look's colour over the grey parts of a portrait and leaves the skin alone.
uniform vec3 tint = vec3(1.0);
uniform float grey : hint_range(0.0, 1.0) = 0.0;
uniform float shade : hint_range(0.0, 1.0) = 0.0;
uniform vec3 wash = vec3(1.0);
uniform float wash_amount : hint_range(0.0, 1.0) = 0.0;
// 1 fades the picture out to a soft circle, for echoes without a frame.
uniform float soft : hint_range(0.0, 1.0) = 0.0;

varying vec2 spot;

void vertex() {
	spot = COLOR.rg * 2.0 - 1.0;
}

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float light = dot(c, vec3(0.299, 0.587, 0.114));
	float vivid = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	c = mix(c, light * tint * 1.25, 0.8 * (1.0 - smoothstep(0.08, 0.24, vivid)));
	c += tint * 0.16 * smoothstep(0.3, 1.1, length(spot)) * (1.0 - light);
	c = mix(c, vec3(dot(c, vec3(0.299, 0.587, 0.114))), grey) * (1.0 - shade);
	c = mix(c, wash, wash_amount);
	COLOR = vec4(c, mix(1.0, 1.0 - smoothstep(0.6, 0.98, length(spot)), soft));
}
