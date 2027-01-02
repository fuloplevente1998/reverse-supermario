shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, depth_draw_never, fog_disabled;
#include "res://assets/materials/painted_ink.gdshaderinc"

instance uniform vec3 heat = vec3(0.0, 0.0, 1.0);
varying vec3 ember;

void vertex() {
    vec3 at = vec3(0.0, 0.1, 0.0);
    float power = heat.z * (1.0 + 0.35 * heat.x);
    vec2 size = vec2(0.68, 0.78);
    ember = vec3(0.60, 0.16, 0.02) * (0.7 + heat.x);
    if (UV2.x > 0.5) {
        float seed = UV2.y;
        float age = fract(TIME * (0.78 + 0.47 * seed) + seed);
        float angle = UV2.x * 4.01 + 0.47 * sin(TIME * 4.0 + seed);
        at.xz = vec2(sin(angle), cos(angle)) * (0.27 + age * 0.28);
        at.y += age * (0.77 + 0.39 * seed);
        size = vec2(0.032, 0.055) * (1.0 - 0.55 * age);
        ember = vec3(2.05, 0.96, 0.18) * smoothstep(0.0, 0.1, age) * (1.0 - age);
    }
    vec4 eye = MODELVIEW_MATRIX * vec4(at * power, 1.0);
    eye.xy += (UV * 2.0 - 1.0) * size * power;
    POSITION = PROJECTION_MATRIX * eye;
}

void fragment() {
    vec2 at = UV * 2.0 - 1.0;
    float falloff = max(0.0, 1.0 - dot(at, at));
    ALBEDO = add(ember * falloff * falloff * heat.z, vec3(0.41));
}
