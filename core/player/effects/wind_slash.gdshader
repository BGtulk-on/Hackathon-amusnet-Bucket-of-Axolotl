// Crescent of wind for Ori's slashes.
// Drawn on a square quad; the arc is centred in the quad.
// Angles are in screen space: 0 = forward (+X), 90 = down, -90 = up.
// The arc sweeps from arc_start_deg to arc_end_deg as progress goes 0 -> 1.
// The outer edge is a circle; the inner edge bulges in the middle, so the band is
// thick in the middle and tapers to points at both ends (a true crescent).
shader_type canvas_item;
// Additive, the shader equivalent of an additive CanvasItemMaterial.
render_mode blend_add, unshaded;

uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform float arc_start_deg = -110.0;
uniform float arc_end_deg = 35.0;
// Outer edge radius in quad units (1.0 = touches the quad edge).
uniform float radius : hint_range(0.1, 1.0) = 0.94;
// Band width at its thickest, in quad units.
uniform float thickness : hint_range(0.0, 1.0) = 0.4;
uniform float softness : hint_range(0.001, 0.3) = 0.05;
uniform vec4 color : source_color = vec4(0.890, 0.957, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 4.0) = 1.15;
// How much of the arc stays visible behind the sweeping head (0..1 of the arc).
uniform float trail_length : hint_range(0.05, 1.0) = 0.85;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float streak_count : hint_range(0.0, 16.0) = 6.0;
uniform float streak_strength : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float theta = degrees(atan(p.y, p.x));

	// Position along the arc: 0 at arc_start, 1 at arc_end, >1 outside.
	float span = arc_end_deg - arc_start_deg;
	float dir = span < 0.0 ? -1.0 : 1.0;
	float travelled = mod((theta - arc_start_deg) * dir, 360.0);
	float t = travelled / max(abs(span), 0.001);

	// Visible segment [tail, head]; s = 0 at the tail, 1 at the head.
	float head = progress;
	float tail = max(progress - trail_length, 0.0);
	float s = (t - tail) / max(head - tail, 0.0001);
	float in_arc = step(0.0, s) * step(s, 1.0);
	float sc = clamp(s, 0.0, 1.0);

	// Crescent profile: thick in the middle, pointed ends.
	float w = thickness * pow(sin(PI * sc), 0.65);
	float outer = radius;
	float inner = outer - w;
	float outer_edge = 1.0 - smoothstep(outer - softness, outer, r);
	float inner_edge = smoothstep(inner, inner + softness, r);
	float band = outer_edge * inner_edge * in_arc * step(0.0005, w);

	// rn: 0 on the inner edge, 1 on the outer (leading) edge.
	float rn = clamp((r - inner) / max(w, 0.0001), 0.0, 1.0);
	float body = mix(0.15, 0.5, rn);
	float leading_edge = pow(rn, 6.0) * 1.4;
	float streaks = pow(0.5 + 0.5 * sin(rn * streak_count * 2.0 * PI + sc * 3.0), 10.0)
			* streak_strength * smoothstep(0.0, 0.4, sc);
	float head_glow = smoothstep(0.55, 1.0, sc) * 0.5;

	float alpha = band * (body + leading_edge + streaks + head_glow) * fade;
	COLOR = vec4(color.rgb * intensity, clamp(alpha, 0.0, 1.0));
}
