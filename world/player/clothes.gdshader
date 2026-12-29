shader_type spatial;
// Dresses a survivor for winter: a coat in the player's colour, dark trousers,
// gloves and boots, and a hat. Only the face of the original picture is kept.

uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform vec3 shirt : source_color;

void fragment() {
	vec3 c = texture(skin, UV).rgb;
	float high = max(c.r, max(c.g, c.b));
	float low = min(c.r, min(c.g, c.b));
	float grey = 1.0 - (high - low) / max(high, 0.01);
	float pale = smoothstep(0.3, 0.45, low) * smoothstep(0.45, 0.6, grey);
	float worn = mix(0.75, 1.0, high);
	vec3 body = mix(vec3(0.075, 0.08, 0.09), shirt, pale) * worn;
	vec3 face = c * vec3(0.72, 0.68, 0.66);
	face = mix(face, shirt * 0.45, smoothstep(0.62, 0.66, COLOR.g));
	ALBEDO = mix(body, face, smoothstep(0.4, 0.6, COLOR.r));
	ROUGHNESS = 0.95;
}
