#version 460 core

// Liquid Glass edge refraction & vibrancy for the floating nav bar (Impeller only).
// Runs directly outside ImageFilter.blur (no intermediate ColorFilter), so Impeller
// strips top-left blur padding and FlutterFragCoord().xy matches screen physical px.
// Pixels inside a thin band along the rounded-rect rim sample the blurred backdrop
// inward with a tiny RGB split, then apply Rec. 709 saturation and light lift / dark dim.

#include <flutter/runtime_effect.glsl>

uniform vec2 u_size;        // 0..1: engine-filled size of the filter input texture (px)
uniform vec2 u_origin;      // 2..3: glass top-left in screen physical px
uniform vec2 u_glass;       // 4..5: glass size in physical px
uniform float u_radius;     // 6: corner radius in physical px
uniform float u_band;       // 7: refraction band width in physical px
uniform float u_strength;   // 8: max inward displacement at the rim in physical px
uniform float u_dispersion; // 9: chromatic split at the rim in physical px
uniform float u_saturation; // 10: Rec. 709 saturation multiplier
uniform float u_scale;      // 11: brightness scale (1 - lift or dim)
uniform float u_offset;     // 12: brightness lift toward white (0 in dark)

uniform sampler2D u_texture;

out vec4 frag_color;

float sdRoundRect(vec2 p, vec2 halfSize, float r) {
  vec2 q = abs(p) - halfSize + vec2(r);
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec4 sampleClamped(vec2 px, vec2 safeMin, vec2 safeMax, vec2 invSize) {
  vec2 clampedPx = clamp(px, safeMin, safeMax);
  vec2 uv = clamp(clampedPx * invSize, vec2(0.0), vec2(1.0));
  return texture(u_texture, uv);
}

void main() {
  vec2 frag = FlutterFragCoord().xy;

  vec2 halfSize = max(u_glass * 0.5, vec2(0.5));
  float r = min(u_radius, min(halfSize.x, halfSize.y));
  vec2 p = frag - u_origin - halfSize;
  float depth = -sdRoundRect(p, halfSize, r); // > 0 inside

  // Outward normal from the SDF gradient.
  vec2 e = vec2(0.5, 0.0);
  vec2 n = vec2(
    sdRoundRect(p + e.xy, halfSize, r) - sdRoundRect(p - e.xy, halfSize, r),
    sdRoundRect(p + e.yx, halfSize, r) - sdRoundRect(p - e.yx, halfSize, r)
  );
  n = n / max(length(n), 1e-4);

  // t: 1 at the rim, 0 at the band's inner edge and everywhere outside it.
  float t = step(0.0, depth) * clamp(1.0 - depth / max(u_band, 1e-4), 0.0, 1.0);
  float bend = t * t * u_strength;
  vec2 base = frag - n * bend; // inward convex-lens sampling

  vec2 safeInset = min(vec2(1.5), halfSize);
  vec2 safeMin = u_origin + safeInset;
  vec2 safeMax = max(safeMin, u_origin + u_glass - safeInset);
  vec2 invSize = 1.0 / max(u_size, vec2(1.0));

  vec4 gSample = sampleClamped(base, safeMin, safeMax, invSize);
  vec3 rgb = gSample.rgb / max(gSample.a, 1e-4);

  if (t > 0.0) {
    vec2 split = n * (u_dispersion * t);
    vec4 rSample = sampleClamped(base + split, safeMin, safeMax, invSize);
    vec4 bSample = sampleClamped(base - split, safeMin, safeMax, invSize);
    rgb.r = rSample.r / max(rSample.a, 1e-4);
    rgb.b = bSample.b / max(bSample.a, 1e-4);
  }

  // Rec. 709 luminance-preserving saturation, then scale + offset.
  float lum = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
  rgb = mix(vec3(lum), rgb, u_saturation);
  rgb = clamp(rgb * u_scale + vec3(u_offset), 0.0, 1.0);

  frag_color = vec4(rgb * gSample.a, gSample.a);
}
