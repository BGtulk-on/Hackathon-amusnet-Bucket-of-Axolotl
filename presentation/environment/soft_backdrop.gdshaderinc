vec3 sample_soft_backdrop(sampler2D image, vec2 uv) {
	// Keep most of the original pixel and soften only its immediate edges.
	vec2 radius = max(vec2(1.2) / vec2(textureSize(image, 0)), 1.35 * fwidth(uv));
	vec2 across = vec2(radius.x, 0.0);
	vec2 down = vec2(0.0, radius.y);
	vec3 neighbors = texture(image, clamp(uv - across, vec2(0.0), vec2(1.0))).rgb
		+ texture(image, clamp(uv + across, vec2(0.0), vec2(1.0))).rgb
		+ texture(image, clamp(uv - down, vec2(0.0), vec2(1.0))).rgb
		+ texture(image, clamp(uv + down, vec2(0.0), vec2(1.0))).rgb;
	return texture(image, uv).rgb * 0.64 + neighbors * 0.09;
}
