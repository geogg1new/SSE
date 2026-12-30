shader_type canvas_item;
// Виньетка, лёгкое расслоение цвета и зерно, как в 2D-версии. При беге добавляется смаз.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float zap = 0.0;
uniform float dust = 0.0;
uniform vec2 pan = vec2(0.0);        // на сколько сдвинулся кадр от поворота головы, в долях экрана
uniform float rush = 0.0;            // смаз от центра к краям при беге
void fragment() {
	vec2 d = SCREEN_UV - 0.5;
	float r = dot(d, d);
	vec2 o = d * (r * 0.012 + zap * 0.03);
	vec3 c = vec3(texture(screen, SCREEN_UV + o).r, texture(screen, SCREEN_UV).g, texture(screen, SCREEN_UV - o).b);
	vec2 v = pan + d * rush * smoothstep(0.02, 0.3, r);
	if (dot(v, v) > 1e-6) {
		float j = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5) - 0.5;
		for (int i = 0; i < 7; i++) c += texture(screen, clamp(SCREEN_UV + v * ((float(i) + j) / 6.0 - 0.5), 0.001, 0.999)).rgb;
		c /= 8.0;
	}
	c = mix(c, vec3(0.62, 0.58, 0.55), dust * 0.55 * (0.7 + 0.3 * sin(SCREEN_UV.x * 9.0 + TIME) * sin(SCREEN_UV.y * 7.0 - TIME * 0.7)));
	c *= 1.0 - smoothstep(0.18, 0.62, r) * 0.7;
	float n = fract(sin(dot(floor(FRAGCOORD.xy * 0.5) + fract(TIME) * 60.0, vec2(12.9898, 78.233))) * 43758.5);
	c += (n - 0.5) * 0.018;
	c = mix(c, vec3(1.0) - c, step(0.5, zap) * step(0.5, fract(TIME * 14.0)) * 0.8);
	COLOR = vec4(c, 1.0);
}
