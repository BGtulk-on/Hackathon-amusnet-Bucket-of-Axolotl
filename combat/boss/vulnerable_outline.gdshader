shader_type canvas_item;

uniform float glow_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float outline_width : hint_range(0.5, 8.0) = 2.5;
uniform float floor_clip_y = 100000.0;
uniform float emerge_rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 emerge_rim_color : source_color = vec4(0.86, 0.45, 0.96, 1.0);

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float in_bounds(vec2 uv) {
	return step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
}

void fragment() {
	if (world_pos.y > floor_clip_y) {
		discard;
	}
	vec4 base = COLOR;
	if (emerge_rim_strength > 0.001 && base.a > 0.01) {
		float dist = max(floor_clip_y - world_pos.y, 0.0);
		float rim = (1.0 - smoothstep(0.0, 26.0, dist)) * emerge_rim_strength;
		base.rgb = mix(base.rgb, emerge_rim_color.rgb, rim * 0.65);
	}
	if (glow_strength <= 0.001) {
		COLOR = base;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE * outline_width;
		vec2 half_px = px * 0.5;
		vec2 diag = px * 0.7071;

		vec2 uv_r = UV + vec2(px.x, 0.0);
		vec2 uv_l = UV - vec2(px.x, 0.0);
		vec2 uv_d = UV + vec2(0.0, px.y);
		vec2 uv_u = UV - vec2(0.0, px.y);
		vec2 uv_dr = UV + vec2(diag.x, diag.y);
		vec2 uv_dl = UV + vec2(-diag.x, diag.y);
		vec2 uv_ur = UV + vec2(diag.x, -diag.y);
		vec2 uv_ul = UV + vec2(-diag.x, -diag.y);

		vec2 huv_r = UV + vec2(half_px.x, 0.0);
		vec2 huv_l = UV - vec2(half_px.x, 0.0);
		vec2 huv_d = UV + vec2(0.0, half_px.y);
		vec2 huv_u = UV - vec2(0.0, half_px.y);

		float a_r = texture(TEXTURE, uv_r).a * in_bounds(uv_r);
		float a_l = texture(TEXTURE, uv_l).a * in_bounds(uv_l);
		float a_d = texture(TEXTURE, uv_d).a * in_bounds(uv_d);
		float a_u = texture(TEXTURE, uv_u).a * in_bounds(uv_u);
		float a_dr = texture(TEXTURE, uv_dr).a * in_bounds(uv_dr);
		float a_dl = texture(TEXTURE, uv_dl).a * in_bounds(uv_dl);
		float a_ur = texture(TEXTURE, uv_ur).a * in_bounds(uv_ur);
		float a_ul = texture(TEXTURE, uv_ul).a * in_bounds(uv_ul);

		float h_r = texture(TEXTURE, huv_r).a * in_bounds(huv_r);
		float h_l = texture(TEXTURE, huv_l).a * in_bounds(huv_l);
		float h_d = texture(TEXTURE, huv_d).a * in_bounds(huv_d);
		float h_u = texture(TEXTURE, huv_u).a * in_bounds(huv_u);

		float outer_max = max(max(max(a_r, a_l), max(a_d, a_u)), max(max(a_dr, a_dl), max(a_ur, a_ul)));
		float inner_max = max(max(h_r, h_l), max(h_d, h_u));
		float outer_halo = clamp(outer_max * 0.55 + inner_max * 0.65, 0.0, 1.0);

		float min_neighbor = min(min(h_r, h_l), min(h_d, h_u));
		float inner_rim = clamp(1.0 - min_neighbor, 0.0, 1.0);

		vec3 skin_rgb = mix(base.rgb, glow_color.rgb, inner_rim * glow_strength * 0.42);
		skin_rgb += glow_color.rgb * glow_strength * 0.07;

		float halo_alpha = outer_halo * (1.0 - base.a) * glow_strength * 0.78;
		float out_alpha = clamp(base.a + halo_alpha, 0.0, 1.0);
		vec3 out_rgb = mix(glow_color.rgb, skin_rgb, base.a);

		COLOR = vec4(out_rgb, out_alpha);
	}
}
