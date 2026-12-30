shader_type spatial;
// Чернильный контур: та же фигура, чуть больше, видна только изнанка.
render_mode unshaded, cull_front, shadows_disabled;
uniform float w = 0.006;
uniform int mode = 0;            // 0 коробка, 1 цилиндр, 2 шар, 3 склеенный меш
uniform vec4 ink : source_color = vec4(0.02, 0.03, 0.07, 1.0);
void vertex() {
	vec3 d = mode == 3 ? CUSTOM0.xyz : mode == 0 ? sign(VERTEX) : (mode == 1 ? vec3(normalize(VERTEX.xz + vec2(1e-5)), sign(VERTEX.y)).xzy : NORMAL);
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += d / s * w * clamp(dist * 0.45, 0.35, 2.2);
}
void fragment() { ALBEDO = ink.rgb; }
