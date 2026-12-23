shader_type canvas_item;
// 위는 투명, 아래로 갈수록 짙어지는 띠(그림 위 글을 읽히게).
uniform vec4 tint : source_color = vec4(0.05, 0.07, 0.125, 0.92);

void fragment() {
	COLOR = vec4(tint.rgb, tint.a * smoothstep(0.0, 0.7, UV.y));
}
