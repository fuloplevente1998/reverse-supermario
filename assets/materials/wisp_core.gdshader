shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://assets/materials/painted_ink.gdshaderinc"

instance uniform vec3 heat = vec3(0.0, 0.0, 1.0); // Warning, hit, life.
varying vec3 shell;
varying float pulse;

void vertex() {
    shell = NORMAL;
    pulse = mix(sin(TIME * 4.0), sin(TIME * 26.0), heat.x);
    float warp = sin(dot(NORMAL, vec3(5.0, 4.0, 2.0)) + TIME * 3.0);
    VERTEX *= heat.z * (1.0 + 0.35 * heat.x) * (1.0 + 0.024 * pulse + 0.03 * warp);
}

// Distance to the seam between the nearest two cells of a dodecahedral lattice.
float seam(vec3 p) {
    vec3 a = abs(p);
    vec3 b = 0.618 * a + 1.618 * a.yzx;
    float c = a.x + a.y + a.z;
    float d = max(b.x, b.y);
    float e = max(b.z, c);
    float second = max(min(d, e), max(min(b.x, b.y), min(b.z, c)));
    return max(d, e) - second;
}

void fragment() {
    vec3 p = normalize(shell);
    float g = heat.x;
    float rim = 1.0 - max(dot(NORMAL, VIEW), 0.0);
    vec3 rock = p + 0.042 * sin(p.zxy * 11.0 + p.yzx * 6.0) + 0.019 * sin(p.yzx * 23.0);
    float crack = seam(rock + 0.23 * cross(rock, vec3(1.0, -0.5, 0.7)));
    float fire = 0.24 + 0.27 * p.y + 0.08 * pulse + 0.12 * sin(p.x * 8.0 + p.z * 6.0 + TIME * 3.0);
    fire += smoothstep(0.42, 0.92, p.y) + 0.88 * rim * rim + 1.12 * g;
    fire += (0.57 + 0.42 * g) * (1.0 - smoothstep(0.0, 0.09 + 0.13 * g, crack));
    vec3 coal = mix(vec3(0.11, 0.048, 0.068), vec3(0.33, 0.15, 0.12), 0.5 + 0.5 * rock.y);
    vec3 paint = mix(coal, vec3(0.93, 0.18, 0.025), smoothstep(0.28, 0.81, fire));
    paint = mix(paint, vec3(1.2, 0.72, 0.07), smoothstep(0.82, 1.39, fire));
    paint = mix(paint, vec3(1.33, 1.14, 0.82), smoothstep(1.27, 1.88, fire));

    // The painted foe's scowl is cut into the front of the sphere.
    float x = abs(p.x);
    vec2 eye = vec2(x - 0.405, p.y - 0.14);
    float lid = eye.y - 0.42 * eye.x - 0.05;
    float socket = max(length(eye * vec2(0.85, 1.0)) - 0.24, lid);
    float mouth = max(abs(p.y + 0.25 + 0.54 * abs(x - 0.126)) - 0.016, x - 0.245);
    float front = smoothstep(0.38, 0.58, p.z);
    float mask = 1.0 - smoothstep(-0.014, 0.023, socket);
    vec3 gold = mix(vec3(1.4, 1.1, 0.39), vec3(1.0, 0.25, 0.01), smoothstep(-0.14, 0.0, socket));
    float pupil = length((eye + vec2(0.048, 0.037)) * vec2(2.35, 1.0));
    gold *= 0.22 + 0.78 * smoothstep(0.075, 0.12, pupil);
    float dark = 1.0 - smoothstep(0.0, 0.055, min(socket, mouth + 0.007));
    paint = mix(paint, mix(vec3(0.087, 0.021, 0.037), gold, mask), dark * front);
    paint = mix(paint, vec3(1.5), heat.y);
    ALBEDO = dye(paint * mix(0.22, 1.0, heat.z));
}
