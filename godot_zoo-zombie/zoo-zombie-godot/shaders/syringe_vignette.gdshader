shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 tint : source_color = vec4(0.25, 0.7, 1.0, 1.0);
uniform float blur_strength : hint_range(0.0, 0.2) = 0.0;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float tint_strength : hint_range(0.0, 0.35) = 0.18;
const int SAMPLE_COUNT = 12;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 radial = uv - vec2(0.5, 0.5);
	vec4 blurred = vec4(0.0);
	for (int i = 0; i < SAMPLE_COUNT; i++) {
		float sample_progress = float(i) / float(SAMPLE_COUNT - 1);
		vec2 sample_uv = uv - radial * blur_strength * sample_progress;
		blurred += texture(screen_texture, sample_uv);
	}
	blurred /= float(SAMPLE_COUNT);
	vec4 original = texture(screen_texture, uv);
	vec3 color = mix(original.rgb, blurred.rgb, intensity);
	color = mix(color, color * tint.rgb, tint_strength * intensity);
	COLOR = vec4(color, 1.0);
}
