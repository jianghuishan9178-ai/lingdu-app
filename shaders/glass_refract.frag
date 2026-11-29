#version 460 core
#include <flutter/runtime_effect.glsl>

// 液态玻璃 · 边缘折射 + 色散
//
// 严格移植素材库「液态玻璃控件」的 mapURL() 算法：
//   1. 圆角矩形 SDF → 每点到边缘的距离 dist
//   2. 边缘法线 normal
//   3. 推力 m = (1 - t)^2.4, t = dist / bezel   ← 只推边缘那一圈
//   4. R/G/B 三通道各推不同倍数 → 色散

uniform vec2 uSize;
uniform float uRadius;
uniform float uBezel;
uniform float uRefract;
uniform float uDisp;

uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
    vec2 p = FlutterFragCoord().xy;
    vec2 halfSize = uSize * 0.5;
    vec2 q = p - halfSize;

    float rr = min(uRadius, min(halfSize.x, halfSize.y));
    if (rr < 0.0) rr = 0.0;

    // --- 圆角矩形 SDF ---
    vec2 qx = abs(q) - (halfSize - rr);
    float dist;
    vec2 nrm;

    if (qx.x > 0.0 && qx.y > 0.0) {
        // 圆角区域：到圆心的距离
        float l = length(qx);
        if (l < 0.0001) l = 0.0001;
        dist = rr - l;
        nrm = (qx / l) * sign(q);
    } else if (qx.x > qx.y) {
        dist = rr - qx.x;
        nrm = vec2(sign(q.x), 0.0);
    } else {
        dist = rr - qx.y;
        nrm = vec2(0.0, sign(q.y));
    }

    // --- 折射推力：只在里边缘 bezel 范围内 ---
    float t = clamp(dist / max(uBezel, 0.001), 0.0, 1.0);
    float m = dist < 0.0 ? 0.0 : pow(1.0 - t, 2.4);

    // --- 色散：三通道各推不同倍数 ---
    float kR = 1.0 + 0.26 * uDisp;
    float kG = 1.0;
    float kB = 1.0 - 0.22 * uDisp;

    vec2 offR = nrm * m * uRefract * kR;
    vec2 offG = nrm * m * uRefract * kG;
    vec2 offB = nrm * m * uRefract * kB;

    vec2 uvR = (p + offR) / uSize;
    vec2 uvG = (p + offG) / uSize;
    vec2 uvB = (p + offB) / uSize;

    // 边界钳制，避免采样到纹理外
    uvR = clamp(uvR, vec2(0.001), vec2(0.999));
    uvG = clamp(uvG, vec2(0.001), vec2(0.999));
    uvB = clamp(uvB, vec2(0.001), vec2(0.999));

    float r = texture(uTexture, uvR).r;
    float g = texture(uTexture, uvG).g;
    float b = texture(uTexture, uvB).b;
    float a = texture(uTexture, uvG).a;

    fragColor = vec4(r, g, b, a);
}