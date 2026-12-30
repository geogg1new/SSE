shader_type spatial;
// Плоское отражение: показывает кадр второй камеры. Лёд мутный, рябит и сильнее отражает под острым углом.
render_mode unshaded, shadows_disabled;
uniform sampler2D view : source_color, filter_linear, repeat_disable;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.9, 0.95, 1.0, 1.0);
uniform vec2 size = vec2(1.0);
uniform vec4 win = vec4(0.0, 0.0, 1.0, 1.0);   // видимый кусок: середина и размер, м
uniform float ice = 0.0;
uniform float off = 0.0;             // простая графика: вместо отражения матовый блик
float ns(vec2 p) { return texture(noise, p).r * 2.0 - 1.0; }
void fragment() {
	vec2 n = vec2(ns(UV * 1.7), ns(UV.yx * 1.9 + 0.4)) - 0.5;
	vec2 uv = vec2(1.0 - UV.x, UV.y) + n * 0.045 * ice;
	uv = vec2(((uv.x - 0.5) * size.x - win.x) / win.z, ((uv.y - 0.5) * size.y + win.y) / win.w) + 0.5;
	vec3 c = texture(view, uv).rgb * tint.rgb;
	c = mix(c, mix(vec3(0.05, 0.09, 0.2), vec3(0.2, 0.3, 0.5), smoothstep(0.02, 0.0, abs(fract((UV.x + UV.y) * 1.3) - 0.5) - 0.1)), off);
	float f = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0);
	float crack = smoothstep(0.01, 0.0, abs(ns(UV * 0.32 + 0.2) - 0.5)) * 0.25;
	vec3 frozen = mix(vec3(0.045, 0.09, 0.2), c, 0.3 + 0.65 * f) + crack * vec3(0.3, 0.42, 0.7);
	ALBEDO = mix(c, frozen, ice);
	float d = length((UV - 0.5) * 2.0) + (ns(UV * 0.16) - 0.5) * 0.7;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA = ice > 0.5 ? step(d, 0.7) : 1.0;
}
