//
//  HelmetPaint.metal
//
//  Not compiled. How one of the 48 helmet pictures becomes a painted helmet.
//  `parts` is the raw picture, 1024 x 1024, loaded as numbers (rgba8Unorm, not sRGB).
//

#include <metal_stdlib>
using namespace metal;

struct Paint {
    float3 body, stripe;       // linear light, see the table
    float3 newBody, newStripe; // while a new color washes over it
    float wash;                // 0 to 1 in 0.62 seconds. Below 0 when there is none
    float light;               // 1, or 0.1 in the dark part of the reveal
    float beam;                // the middle of the beam, from -90 to 600 in picture points. Below -100 when there is none
};

//            linear red, green, blue
// black      0.012  0.012  0.014
// red        0.800  0.018  0.006
// gold       0.930  0.235  0.004
// green      0.004  0.210  0.145
// blue       0.012  0.115  0.620
// purple     0.170  0.055  0.660
// white      0.800  0.790  0.770
// primer     0.300  0.300  0.315   (nothing chosen yet)

// The three kinds of light are saved as a square root, up to 4.
static float light(float v) { return 4.0 * v * v; }

static float4 paintedHelmet(texture2d<float> parts, uint2 p /* 0 to 511 */, constant Paint &c) {
    float fixedLight  = light(parts.read(p).r);
    float bodyLight   = light(parts.read(p + uint2(512, 0)).r);
    float stripeLight = light(parts.read(p + uint2(0, 512)).r);
    float alpha       = parts.read(p + uint2(512, 512)).r;
    float2 q = float2(p);

    float3 body = c.body, stripe = c.stripe;
    float edge = 0;
    if (c.wash >= 0) {
        // A wave from the top left to the bottom right, with a bright edge.
        float m = (c.wash * 760 - 90 - (q.x * 0.55 + q.y * 0.75) + 9 * sin(q.x * 0.05 + c.wash * 6)) / 26;
        if (m > 0) { body = c.newBody; stripe = c.newStripe; }
        if (m > -1 && m < 1.6) edge = (bodyLight + stripeLight) * 0.16; // only the part that changes
    }
    if (c.light < 1 || c.beam > -100) {
        float z = (q.x - c.beam) / 74, h = c.beam > -100 ? exp(-z * z) : 0;
        fixedLight  *= c.light + h * 1.5;
        bodyLight   *= c.light + h * 0.8;
        stripeLight *= c.light + h * 0.8;
    }

    float3 v = fixedLight + bodyLight * body + stripeLight * stripe + edge;
    // Bright light rolls off softly, then sRGB.
    float3 x = v * 0.82;
    float3 y = min(1.0, x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14));
    float3 s = select(1.055 * pow(y, 1 / 2.4) - 0.055, 12.92 * y, y <= 0.0031308);
    return float4(s, alpha); // not multiplied with alpha
}
