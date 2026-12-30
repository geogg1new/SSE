shader_type spatial;
render_mode cull_disabled;
// Стена: снаружи отделка, внутри выреза сырой кирпич, заделанное место темнее, пока сохнет.
uniform sampler2D finish : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D finish_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D raw : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D raw_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D finish_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.3, 0.42, 0.7, 1.0);
uniform vec4 low : source_color = vec4(0.16, 0.25, 0.5, 1.0);
uniform vec4 raw_tint : source_color = vec4(1.0);
uniform float low_h = 0.0;
uniform float scale = 0.8;
uniform float out_x = 999.0;         // правее улица: другая отделка и белая полоса на границе
uniform sampler2D out_tex : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec2 uv = p.xy * scale * vec2(1.0, -1.0);
	vec2 ruv = vec2(p.x + p.z, p.y) * 1.3;
	vec3 out_c = texture(finish, uv).rgb * (p.y < low_h ? low.rgb : tint.rgb);
	if (low_h > 0.0) out_c *= smoothstep(0.004, 0.012, abs(p.y - low_h));
	if (p.x > out_x) out_c = texture(out_tex, uv).rgb * vec3(0.42, 0.55, 0.78);
	if (abs(p.x - out_x) < 0.02) out_c = vec3(0.85, 0.88, 0.95);
	out_c *= mix(1.0, texture(noise, p.xy * 0.23).r, 0.5) * 1.3;
	vec3 patch_c = texture(grain, uv * 3.0).rgb * vec3(0.72, 0.71, 0.7);
	vec3 in_c = texture(raw, ruv).rgb * raw_tint.rgb * mix(0.8, 0.45, clamp(-p.z * 9.0, 0.0, 1.0));
	vec3 c = mix(mix(out_c, patch_c, COLOR.g), in_c, COLOR.r);
	ALBEDO = c * mix(1.0, 0.12, COLOR.b);
	ROUGHNESS = mix(texture(finish_r, uv).r, 0.95, max(COLOR.r, COLOR.g));
	NORMAL_MAP = mix(texture(finish_n, uv).rgb, texture(raw_n, ruv).rgb, COLOR.r);
}
