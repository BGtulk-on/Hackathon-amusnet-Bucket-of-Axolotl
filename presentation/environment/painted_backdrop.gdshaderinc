float backdrop_luma(vec3 color) {
	return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

vec3 paint_backdrop(sampler2D image, vec2 uv) {
	vec2 radius = max(vec2(6.0) / vec2(textureSize(image, 0)), 2.5 * fwidth(uv));
	vec3 center = texture(image, uv).rgb;
	float center_value = backdrop_luma(center);
	vec3 sum = center * 2.0;
	float weight_sum = 2.0;
	float contour = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			if (x != 0 || y != 0) {
				vec2 offset = vec2(float(x), float(y)) * radius;
				vec3 neighbor = texture(image, clamp(uv + offset, vec2(0.0), vec2(1.0))).rgb;
				float contrast = abs(backdrop_luma(neighbor) - center_value);
				float weight = 1.0 - smoothstep(0.045, 0.19, contrast);
				sum += neighbor * weight;
				weight_sum += weight;
				contour = max(contour, contrast);
			}
		}
	}
	vec3 paint = sum / weight_sum;
	float value = backdrop_luma(paint);
	float bands = value * 13.0;
	float stepped = (floor(bands) + smoothstep(0.28, 0.72, fract(bands))) / 13.0;
	paint = mix(vec3(value), paint, 1.22) + vec3((stepped - value) * 0.72);
	float ink = smoothstep(0.10, 0.33, contour) * 0.26;
	return max(paint, vec3(0.0)) * (1.0 - ink);
}
