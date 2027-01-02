shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://assets/materials/painted_ink.gdshaderinc"

instance uniform vec3 heat = vec3(0.0, 0.0, 1.0);
instance uniform vec2 drift = vec2(0.0);
varying float flame;

void vertex() {
    float h = UV.x;
    float seed = UV.y;
    float beat = TIME * (6.0 + 3.0 * seed) + seed * 23.0;
    float flicker = mix(sin(beat), sin(beat * 2.8), heat.x);
    float curl = beat - 6.0 * h;
    vec2 sway = vec2(sin(curl), cos(curl * 0.83));
    VERTEX.xz += h * (drift * h + 0.076 * sway);
    VERTEX.y += h * (0.079 * flicker + 0.18 * heat.x);
    VERTEX *= heat.z * (1.0 + heat.x * 0.35);
    flame = 1.0 - h + 0.11 * sin(curl) + 0.065 * flicker + 0.12 * heat.x;
}

void fragment() {
    float hot = flame + 0.24 * max(0.0, dot(NORMAL, VIEW));
    vec3 paint = mix(vec3(0.72, 0.038, 0.03), vec3(1.17, 0.39, 0.02), smoothstep(0.035, 0.43, hot));
    paint = mix(paint, vec3(1.28, 0.92, 0.12), smoothstep(0.41, 0.82, hot));
    paint = mix(paint, vec3(1.45, 1.25, 0.86), smoothstep(0.81, 1.16, hot));
    ALBEDO = dye(mix(paint, vec3(1.5), heat.y) * heat.z);
}
