shader_type spatial;
render_mode cull_disabled;
// Lays a repeating picture over the ground or road while keeping the colors each
// world already has. The picture is divided by its own average color (its smallest
// mipmap), so one grass picture works for a green meadow and an orange one.

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float meters = 6.0;  // how wide one copy of the picture is
uniform float strength : hint_range(0.0, 4.0) = 1.0;  // above 1 makes the picture bolder
uniform float own_color : hint_range(0.0, 1.0) = 0.0;  // 1 shows the picture in its own colors

varying vec2 spot;

void vertex() {
	spot = VERTEX.xz / meters;
}

void fragment() {
	vec3 avg = max(textureLod(tex, vec2(0.5), 12.0).rgb, vec3(0.02));
	vec3 close = texture(tex, spot).rgb / avg;
	vec3 wide = texture(tex, spot * 0.23 + vec2(0.37, 0.11)).rgb / avg;  // breaks up the repeating
	vec3 detail = close * mix(vec3(1.0), wide, 0.35);
	vec3 tinted = COLOR.rgb * (vec3(1.0) + (detail - vec3(1.0)) * strength);
	ALBEDO = clamp(mix(tinted, texture(tex, spot).rgb * strength, own_color), 0.0, 1.0);
	ROUGHNESS = 0.9;
}
