shader_type spatial;
// Winter wear for the realistic people: a dirty coat in one colour above the
// belt, dark trousers below. The dead have grey skin and old blood.
// Vertex colour: red is the height at rest, green is how much is a hand.

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, filter_linear_mipmap;
uniform vec3 coat : source_color;
uniform float is_skin;
uniform float dead;
uniform float belt;
uniform float bloody;
uniform float flash;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 c = texture(picture, UV).rgb;
	float light = dot(c, vec3(0.3, 0.59, 0.11));
	float height = COLOR.r * 2.0;
	float skin = max(is_skin, smoothstep(0.5, 0.8, COLOR.g));
	float dirt = noise(UV * 9.0) * 0.6 + noise(UV * 31.0) * 0.4;
	vec3 cloth = coat * (0.3 + light * 1.1);
	vec3 legs = mix(vec3(light), c, 0.35) * vec3(0.34, 0.34, 0.36);
	cloth = mix(legs, cloth, smoothstep(belt, belt + 0.02, height));
	cloth *= mix(0.45, 1.05, smoothstep(0.25, 0.65, dirt));
	vec3 bare = mix(vec3(light), c, 0.75) * mix(0.68, 0.85, dirt);
	vec3 cold = light * vec3(0.62, 0.68, 0.6) * mix(0.55, 1.1, dirt);
	bare = mix(bare, cold, dead);
	vec3 result = mix(cloth, bare, skin);
	float stain = dead * bloody * smoothstep(0.58, 0.66, noise(UV * 6.0 + 3.7) * 0.7 + noise(UV * 40.0) * 0.3);
	stain *= smoothstep(0.7, 1.2, height);
	result = mix(result, vec3(0.045, 0.008, 0.006), stain * 0.85);
	ALBEDO = result;
	NORMAL_MAP = texture(bump, UV).rgb;
	ROUGHNESS = mix(0.92, 0.7, stain);
	EMISSION = vec3(0.9, 0.3, 0.2) * flash * 0.6;
}
