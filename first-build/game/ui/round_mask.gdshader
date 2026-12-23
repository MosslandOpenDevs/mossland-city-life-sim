shader_type canvas_item;
// 그림을 둥근 모서리(또는 원)로 자른다. radius는 화면 픽셀(그리는 칸 기준), circle이면 원.
uniform float radius = 16.0;
uniform bool circle = false;
uniform vec2 box_size = vec2(100.0, 100.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec2 p = UV * box_size;
	float a = 1.0;
	if (circle) {
		vec2 d = UV - vec2(0.5);
		a = 1.0 - smoothstep(0.49, 0.5, length(d));
	} else {
		vec2 q = abs(p - box_size * 0.5) - (box_size * 0.5 - vec2(radius));
		float dist = length(max(q, 0.0)) - radius;
		a = 1.0 - smoothstep(-1.0, 0.0, dist);
	}
	COLOR = vec4(c.rgb, c.a * a);
}
