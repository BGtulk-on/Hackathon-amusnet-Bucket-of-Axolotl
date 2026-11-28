shader_type canvas_item;
render_mode unshaded;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 origin_uv = vec2(0.5, 0.53);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 aspect_uv = (UV - origin_uv) * vec2(1.7777, 1.0);
	float dist = length(aspect_uv);
	float angle = atan(aspect_uv.y, aspect_uv.x);

	// Mystical etheric rays and soft mist ripples
	float rays = sin(angle * 7.0 + TIME * 2.2) * 0.05 + sin(angle * 13.0 - TIME * 1.6) * 0.03;
	float mist = noise(UV * 6.5 + vec2(TIME * 0.4, -TIME * 0.3)) * 0.14;

	float radius = mix(0.0, 2.35, pow(progress, 0.72));
	float wave = smoothstep(radius + 0.25, max(0.0, radius - 0.35), dist + rays + mist * (1.0 - progress));
	float ring = exp(-abs(dist - radius * 0.88) * 10.0) * (1.0 - progress) * 0.75;

	float alpha = clamp(wave + ring + smoothstep(0.65, 1.0, progress), 0.0, 1.0);
	vec3 etheric_white = mix(vec3(0.88, 0.93, 1.0), vec3(1.0, 1.0, 1.0), clamp(progress * 1.25, 0.0, 1.0));
	COLOR = vec4(etheric_white, alpha * step(0.001, progress));
}
