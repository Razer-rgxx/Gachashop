shader_type spatial;
// 베이스플레이트 바닥: 회색 판에 1m 가는 줄, 4m 굵은 줄(로블록스 Baseplate처럼). 멀수록 줄이 흐려져 깜빡이지 않는다.
uniform vec3 base_color : source_color = vec3(0.36, 0.37, 0.39);
uniform vec3 line_color : source_color = vec3(0.27, 0.28, 0.3);
uniform float cell = 1.0;
uniform float major = 4.0;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grid(vec2 p, float size, float width) {
	vec2 g = abs(fract(p / size - 0.5) - 0.5) / fwidth(p / size);
	return 1.0 - clamp(min(g.x, g.y) / width, 0.0, 1.0);
}

void fragment() {
	float fine = grid(wpos.xz, cell, 1.0) * 0.5;
	float big = grid(wpos.xz, major, 1.6);
	float fade = clamp(1.0 - length(wpos.xz - CAMERA_POSITION_WORLD.xz) / 120.0, 0.0, 1.0);
	float l = max(fine, big) * fade;
	ALBEDO = mix(base_color, line_color, l);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
