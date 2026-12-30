shader_type spatial;
// Луч света: края мягкие, внутри медленно плывёт пыль. Замена объёмному туману, которого нет в этом рендере.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 color : source_color = vec4(1.0);
uniform float power = 0.1;
varying vec3 wp;
float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float down = pow(clamp(1.0 - UV.y * 2.0, 0.0, 1.0), 1.3) * smoothstep(0.0, 0.22, UV.y * 2.0);          // у цилиндра бок занимает верхнюю половину развёртки
	float n = noise(wp * 3.1 + vec3(TIME * 0.06, -TIME * 0.09, TIME * 0.04)) * 0.65 + noise(wp * 8.0 - vec3(TIME * 0.1, TIME * 0.05, 0.0)) * 0.35;
	float near = smoothstep(0.15, 1.2, length(VERTEX));               // не слепит, когда стоишь внутри
	ALBEDO = color.rgb;
	ALPHA = power * edge * down * near * (0.45 + 1.1 * n);
}
