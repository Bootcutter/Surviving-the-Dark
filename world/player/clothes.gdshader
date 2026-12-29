shader_type spatial;
// Colours the pale shirt of a survivor and leaves skin, hair and dirt alone.

uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform vec3 shirt : source_color;

void fragment() {
	vec3 c = texture(skin, UV).rgb;
	float high = max(c.r, max(c.g, c.b));
	float low = min(c.r, min(c.g, c.b));
	float pale = smoothstep(0.3, 0.45, low) * smoothstep(0.55, 0.4, (high - low) / max(high, 0.01));
	ALBEDO = mix(c * 0.85, shirt * high * 1.2, pale);
	ROUGHNESS = 0.9;
}
