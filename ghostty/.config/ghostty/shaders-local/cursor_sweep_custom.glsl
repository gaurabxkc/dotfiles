// cursor_sweep_custom.glsl -- tuned derivative of shaders/cursor_sweep.glsl
//
// The pristine upstream clone lives one directory over in shaders/ and is never
// edited, so `git -C shaders pull` stays conflict-free and there is always a
// baseline to diff this file against:
//     diff ../shaders/cursor_sweep.glsl cursor_sweep_custom.glsl
//
// Local changes vs upstream:
//   * retuned DURATION / TRAIL_LENGTH, EaseOutCubic -> EaseOutQuint
//   * THRESHOLD_MIN_DISTANCE hoisted out of mainImage (upstream hardcodes 1.5)
//   * FADE_*  -- alpha gradient along the trail (upstream sweep is flat alpha)
//   * TRAIL_COLOR global -> trailColor(), which drops a compiler warning
//   * GLOW_*  -- soft outer halo (nothing upstream has this)

// sRGB -> Linear conversion (needed because Ghostty passes sRGB values but the shader pipeline operates in linear color space)
vec3 sRGBToLinear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

// --- CONFIGURATION ---
// Trail colour, following the theme's cursor colour. Deliberately a function
// and not upstream's `vec4 TRAIL_COLOR = ...` global: a global initialized from
// a uniform is not a constant expression, and Mesa flags it at compile time
// ("TRAIL_COLOR used uninitialized" -- visible in `ghostty` stderr with the
// stock shader too). Benign in practice on this GPU, but not worth inheriting.
// For a fixed colour: return vec4(sRGBToLinear(vec3(0.2, 0.6, 1.0)), 0.5);
vec4 trailColor() {
    return vec4(sRGBToLinear(iCurrentCursorColor.rgb), iCurrentCursorColor.a);
}
const float DURATION = 0.25; // in seconds -- 0.2 upstream; the longer trail needs the extra beat
const float TRAIL_LENGTH = 0.85; // 0.0 = no trail, 1.0 = starts at the previous cell (0.5 upstream)
const float BLUR = 2.0; // blur size in pixels (for antialiasing)

// How far the cursor must move before a trail is drawn, in cursor heights.
// Upstream hardcodes 1.5 inside mainImage, which means only big jumps smear.
// 0.8 catches single-line j/k hops, which is where the effect is actually seen.
// THIS IS THE FIRST KNOB TO RAISE (back toward 1.5) if typing ever feels busy.
const float THRESHOLD_MIN_DISTANCE = 0.8;

// Alpha gradient along the trail: solid at the cursor, dissolving toward the
// tail, so the smear ends in a fade instead of a hard edge. Ported in spirit
// from cursor_warp.glsl, which is the only upstream shader that has it.
const float FADE_ENABLED = 1.0;  // 0.0 = flat alpha, i.e. upstream behaviour
const float FADE_EXPONENT = 2.5; // higher = the fade bites closer to the cursor

// Soft outer halo around the trail. Costs nothing when idle -- it is computed
// inside the same branch as the trail itself, which only runs while moving.
const float GLOW_STRENGTH = 0.35; // 0.0 disables
const float GLOW_RADIUS = 0.02;   // normalized units (screen height = 2.0)

// --- CONSTANTS for easing functions ---
const float PI = 3.14159265359;
const float C1_BACK = 1.70158;
const float C2_BACK = C1_BACK * 1.525;
const float C3_BACK = C1_BACK + 1.0;
const float C4_ELASTIC = (2.0 * PI) / 3.0;
const float C5_ELASTIC = (2.0 * PI) / 4.5;
const float SPRING_STIFFNESS = 9.0;
const float SPRING_DAMPING = 0.9;

// --- EASING FUNCTIONS ---

// // Linear
// float ease(float x) {
//     return x;
// }

// // EaseOutQuad
// float ease(float x) {
//     return 1.0 - (1.0 - x) * (1.0 - x);
// }

// NOTE: whatever is uncommented here must rise monotonically to exactly 1.0.
// The shrink is mix(tailStart, head, ease(progress)) -- an easing that
// overshoots 1.0 (Back / Elastic / Spring, all listed below) extrapolates
// PAST the cursor and flips the trail out the far side.

// // EaseOutCubic  (upstream default)
// float ease(float x) {
//     return 1.0 - pow(1.0 - x, 3.0);
// }

// // EaseOutQuart
// float ease(float x) {
//     return 1.0 - pow(1.0 - x, 4.0);
// }

// EaseOutQuint -- snappier launch than cubic, longer settle
float ease(float x) {
    return 1.0 - pow(1.0 - x, 5.0);
}

// // EaseOutSine
// // float ease(float x) {
// //     return sin((x * PI) / 2.0);
// // }

// // EaseOutExpo
// float ease(float x) {
//     return x == 1.0 ? 1.0 : 1.0 - pow(2.0, -10.0 * x);
// }

// // EaseOutCirc
// float ease(float x) {
//     return sqrt(1.0 - pow(x - 1.0, 2.0));
// }

// // EaseOutBack
// float ease(float x) {
//     return 1.0 + C3_BACK * pow(x - 1.0, 3.0) + C1_BACK * pow(x - 1.0, 2.0);
// }

// // EaseOutElastic
// float ease(float x) {
//     return x == 0.0 ? 0.0
//          : x == 1.0 ? 1.0
//                     : pow(2.0, -10.0 * x) * sin((x * 10.0 - 0.75) * C4_ELASTIC) + 1.0;
// }

// Parametric Spring
// float ease(float x) {
//     x = clamp(x, 0.0, 1.0);
//     float decay = exp(-SPRING_DAMPING * SPRING_STIFFNESS * x);
//     float freq = sqrt(SPRING_STIFFNESS * (1.0 - SPRING_DAMPING * SPRING_DAMPING));
//     float osc = cos(freq * 6.283185 * x) + (SPRING_DAMPING * sqrt(SPRING_STIFFNESS) / freq) * sin(freq * 6.283185 * x);
//     return 1.0 - decay * osc;
// }

float getSdfRectangle(in vec2 point, in vec2 center, in vec2 halfSize)
{
    vec2 d = abs(point - center) - halfSize;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// Based on Inigo Quilez's 2D distance functions article: https://iquilezles.org/articles/distfunctions2d/
// Potencially optimized by eliminating conditionals and loops to enhance performance and reduce branching

float seg(in vec2 p, in vec2 a, in vec2 b, inout float s, float d) {
    vec2 e = b - a;
    vec2 w = p - a;
    vec2 proj = a + e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
    float segd = dot(p - proj, p - proj);
    d = min(d, segd);

    float c0 = step(0.0, p.y - a.y);
    float c1 = 1.0 - step(0.0, p.y - b.y);
    float c2 = 1.0 - step(0.0, e.x * w.y - e.y * w.x);
    float allCond = c0 * c1 * c2;
    float noneCond = (1.0 - c0) * (1.0 - c1) * (1.0 - c2);
    float flip = mix(1.0, -1.0, step(0.5, allCond + noneCond));
    s *= flip;
    return d;
}

float getSdfParallelogram(in vec2 p, in vec2 v0, in vec2 v1, in vec2 v2, in vec2 v3) {
    float s = 1.0;
    float d = dot(p - v0, p - v0);

    d = seg(p, v0, v3, s, d);
    d = seg(p, v1, v0, s, d);
    d = seg(p, v2, v1, s, d);
    d = seg(p, v3, v2, s, d);

    return s * sqrt(d);
}

vec2 normalize(vec2 value, float isPosition) {
    return (value * 2.0 - (iResolution.xy * isPosition)) / iResolution.y;
}

float antialising(float distance) {
	return 1. - smoothstep(0., normalize(vec2(BLUR, BLUR), 0.).x, distance);
}

float getTopVertexFlag(vec2 a, vec2 b) {
    float condition1 = step(b.x, a.x) * step(a.y, b.y); // a.x < b.x && a.y > b.y
    float condition2 = step(a.x, b.x) * step(b.y, a.y); // a.x > b.x && a.y < b.y

    // if neither condition is met, return 1 (else case)
    return 1.0 - max(condition1, condition2);
}

vec2 getRectangleCenter(vec4 rectangle) {
    return vec2(rectangle.x + (rectangle.z / 2.), rectangle.y - (rectangle.w / 2.));
}


void mainImage(out vec4 fragColor, in vec2 fragCoord){
    #if !defined(WEB)
    fragColor = texture(iChannel0, fragCoord.xy / iResolution.xy);
    #endif

    // normalization & setup(-1, 1 coords)
    vec2 vu = normalize(fragCoord, 1.);
    vec2 offsetFactor = vec2(-.5, 0.5);
    
    vec4 currentCursor = vec4(normalize(iCurrentCursor.xy, 1.), normalize(iCurrentCursor.zw, 0.));
    vec4 previousCursor = vec4(normalize(iPreviousCursor.xy, 1.), normalize(iPreviousCursor.zw, 0.));

    vec2 centerCC = currentCursor.xy - (currentCursor.zw * offsetFactor);
    vec2 centerCP = previousCursor.xy - (previousCursor.zw * offsetFactor);

    float sdfCurrentCursor = getSdfRectangle(vu, centerCC, currentCursor.zw * 0.5);
    
     float lineLength = distance(centerCC, centerCP);
	
     vec4 newColor = vec4(fragColor);
	
     float minDist = currentCursor.w * THRESHOLD_MIN_DISTANCE;
     float progress = clamp((iTime - iTimeCursorChange) / DURATION, 0.0, 1.0);
     if (lineLength > minDist) {
         // --- Animation Logic ---
         float shrinkFactor = ease(progress);

        // detect straight moves
        vec2 delta = abs(centerCC - centerCP);
        float threshold = 0.001;
        float isHorizontal = step(delta.y, threshold);
        float isVertical = step(delta.x, threshold);
        float isStraightMove = max(isHorizontal, isVertical);

        // -- Making parallelogram sdf (diagonal moves) ---
        float topVertexFlag = getTopVertexFlag(currentCursor.xy, previousCursor.xy);
        float bottomVertexFlag = 1.0 - topVertexFlag;
        vec2 v0 = vec2(currentCursor.x + currentCursor.z * topVertexFlag, currentCursor.y - currentCursor.w);
        vec2 v1 = vec2(currentCursor.x + currentCursor.z * bottomVertexFlag, currentCursor.y);
        vec2 v2_full = vec2(previousCursor.x + currentCursor.z * bottomVertexFlag, previousCursor.y);
        vec2 v3_full = vec2(previousCursor.x + currentCursor.z * topVertexFlag, previousCursor.y - previousCursor.w);

        vec2 v2_start = mix(v1, v2_full, TRAIL_LENGTH);
        vec2 v3_start = mix(v0, v3_full, TRAIL_LENGTH);
        vec2 v2_anim = mix(v2_start, v1, shrinkFactor);
        vec2 v3_anim = mix(v3_start, v0, shrinkFactor);
        
        float sdfTrail_diag = getSdfParallelogram(vu, v0, v1, v2_anim, v3_anim);

        // --- Making rectangle sdf (straight moves) ---
        vec2 min_center = min(centerCP, centerCC);
        vec2 max_center = max(centerCP, centerCC);

        vec2 bBoxSize_full = (max_center - min_center) + currentCursor.zw;
        vec2 bBoxCenter_full = (min_center + max_center) * 0.5;

        vec2 bBoxSize_start = mix(currentCursor.zw, bBoxSize_full, TRAIL_LENGTH);
        vec2 bBoxCenter_start = mix(centerCC, bBoxCenter_full, TRAIL_LENGTH);

        vec2 animSize = mix(bBoxSize_start, currentCursor.zw, shrinkFactor);
        vec2 animCenter = mix(bBoxCenter_start, centerCC, shrinkFactor);

        float sdfTrail_rect = getSdfRectangle(vu, animCenter, animSize * 0.5);

        // -- Selecting and drawing the trail sdf --
        float sdfTrail = mix(sdfTrail_diag, sdfTrail_rect, isStraightMove);

        // -- Fade gradient along the trail --
        // Both branches above animate from a TRAIL_LENGTH-scaled start toward
        // the cursor by the same shrinkFactor, so the animated tail centre can
        // be rebuilt from the two cursor centres without touching either SDF.
        vec2 tailStart = mix(centerCC, centerCP, TRAIL_LENGTH);
        vec2 tailNow = mix(tailStart, centerCC, shrinkFactor);
        vec2 fadeAxis = centerCC - tailNow;
        // max() guards the last frames, where the tail has collapsed onto the
        // cursor and the axis length goes to zero.
        float axisLen2 = max(dot(fadeAxis, fadeAxis), 1e-6);
        float alongTrail = clamp(dot(vu - tailNow, fadeAxis) / axisLen2, 0.0, 1.0); // 0 = tail, 1 = cursor
        float fade = mix(1.0, pow(alongTrail, FADE_EXPONENT), FADE_ENABLED);

        // -- Glow, drawn under the trail --
        // sdfTrail is signed, so positive is outside the shape; clamping at 0
        // keeps the interior at full strength instead of wrapping around.
        vec4 trail = trailColor();
        float glow = exp(-max(sdfTrail, 0.0) / GLOW_RADIUS) * GLOW_STRENGTH * fade;
        newColor = mix(newColor, vec4(trail.rgb, newColor.a), glow);

        float trailAlpha = antialising(sdfTrail) * fade;
        newColor = mix(newColor, trail, trailAlpha);

        // Punch hole
        newColor = mix(newColor, fragColor, step(sdfCurrentCursor, 0.));
    }


    fragColor = newColor;
}
