#version 460 core
#include <flutter/runtime_effect.glsl>

// 液态玻璃 · 边缘折射 + 色散
// 移植自素材库「六层做法」的位移图算法：
//   1. 圆角矩形 SDF 算出每点到边的距离 dist
//   2. 边缘法线 normal
//   3. 推力 m = (1 - t)^2.4，t = dist / bezel
//   4. 三个通道各推不同距离 → 色散

uniform vec2 uSize;       // 元素尺寸
uniform float uRadius;    // 圆角
uniform float uBezel;     // 折射带宽度
uniform float uRefract;   // 位移强度
uniform float uDisp;      // 色散强度

uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
    vec2 p = FlutterFragCoord().xy;
    vec2 half_size = uSize * 0.5;
    vec2 q = p - half_size;

    float rr = min(uRadius, min(half_size.x, half_size.y));

    // SDF: 到圆角矩形边缘的距离
    vec2 qx = abs(q) - (half_size - rr);
    float dist;
    vec2 nrm;

    if (qx.x > 0.0 && qx.y > 0.0) {
        // 圆角区域
        float l = length(qx);
        dist = rr - l;
        nrm = normalize(qx) * sign(q);
    } else if (qx.x > qx.y) {
        dist = rr - qx.x;
        nrm = vec2(sign(q.x), 0.0);
    } else {
        dist = rr - qx.y;
        nrm = vec2(0.0, sign(q.y));
    }

    // 折射推力：边缘最强，内部为 0
    float t = clamp(dist / uBezel, 0.0, 1.0);
    float m = dist < 0.0 ? 0.0 : pow(1.0 - t, 2.4);

    // 色散：R/G/B 三通道各推不同距离
    float k0 = 1.0 + 0.26 * uDisp;
    float k1 = 1.0;
    float k2 = 1.0 - 0.22 * uDisp;

    vec2 offset0 = nrm * m * uRefract * k0;
    vec2 offset1 = nrm * m * uRefract * k1;
    vec2 offset2 = nrm * m * uRefract * k2;

    // 采样（坐标翻转，因为 Flutter 纹理是 Y 向下的）
    vec2 uv0 = (p + offset0) / uSize;
    vec2 uv1 = (p + offset1) / uSize;
    vec2 uv2 = (p + offset2) / uSize;

    float r = texture(uTexture, uv0).r;
    float g = texture(uTexture, uv1).g;
    float b = texture(uTexture, uv2).b;
    float a = texture(uTexture, uv1).a;

    fragColor = vec4(r, g, b, a);
}
