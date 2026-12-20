shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

uniform sampler2D texture_albedo : source_color;
uniform float sprite_scale = 1.0;
uniform vec3 sprite_color = vec3(0.0, 0.0, 0.0);

void vertex() {
    MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
        INV_VIEW_MATRIX[0] * sprite_scale,
        INV_VIEW_MATRIX[1] * sprite_scale,
        INV_VIEW_MATRIX[2] * sprite_scale,
        MODEL_MATRIX[3]
    );
}

void fragment() {
    vec4 tex = texture(texture_albedo, UV);
    ALBEDO = sprite_color;
    ALPHA = tex.a;
}