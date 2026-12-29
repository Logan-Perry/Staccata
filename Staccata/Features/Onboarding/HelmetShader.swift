//
//  HelmetShader.swift
//  Staccata
//

import simd

/// What the shader gets for one frame. The same order as `Shot` in the source below.
nonisolated struct HelmetShot: Equatable {
    /// The middle and the size of the picture, and the size of the screen, all in pixels.
    var place = SIMD4<Float>()
    var screen = SIMD4<Float>()
    var body = SIMD4<Float>()
    var stripe = SIMD4<Float>()
    var newBody = SIMD4<Float>()
    var newStripe = SIMD4<Float>()
    /// The wash, the light, the beam and the opacity. Below 0 there is no wash, and below -100 no beam.
    var look = SIMD4<Float>()
    /// How dark the shadow under it is.
    var shadow = SIMD4<Float>()
}

/// Turns one picture of the helmet into a painted one. Compiled when the app needs it, which takes a few milliseconds.
nonisolated enum HelmetShader {
    static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct Shot { float4 place, screen, body, stripe, newBody, newStripe, look, shadow; };
    struct Corner { float4 position [[position]]; float2 q; };

    vertex Corner helmetCorner(uint id [[vertex_id]], constant Shot &shot [[buffer(0)]]) {
        float2 unit = float2(id & 1, id >> 1);
        float2 pixel = shot.place.xy + (unit - 0.5) * shot.place.z;
        Corner out;
        out.position = float4(pixel.x / shot.screen.x * 2 - 1, 1 - pixel.y / shot.screen.y * 2, 0, 1);
        out.q = unit * 512;
        return out;
    }

    // The three kinds of light are saved as a square root, up to 4.
    static float3 light(float3 v) { return 4 * v * v; }

    // All four parts at one place. Never reads over the edge of a part.
    static float4 parts(texture2d<float> picture, float2 q) {
        float2 at = clamp(q - 0.5, 0.0, 511.0);
        uint2 a = uint2(at), b = min(a + 1, 511);
        float2 f = at - float2(a);
        float4 sum = 0;
        for (int i = 0; i < 4; i++) {
            uint2 p = uint2(i & 1 ? b.x : a.x, i >> 1 ? b.y : a.y);
            float weight = (i & 1 ? f.x : 1 - f.x) * (i >> 1 ? f.y : 1 - f.y);
            float alpha = picture.read(p + 512).r;
            float3 v = float3(picture.read(p).r, picture.read(p + uint2(512, 0)).r, picture.read(p + uint2(0, 512)).r);
            // Weighted with the alpha, so the empty space around the helmet does not darken its edge.
            sum += weight * float4(light(v) * alpha, alpha);
        }
        return sum;
    }

    fragment float4 helmetPaint(Corner in [[stage_in]], constant Shot &c [[buffer(0)]], texture2d<float> picture [[texture(0)]]) {
        float2 q = in.q;
        // When it is small, one pixel on screen is the average of many.
        float each = 512 / c.place.z;
        int n = clamp(int(ceil(each)), 1, 6);
        float4 sum = 0;
        for (int y = 0; y < n; y++) {
            for (int x = 0; x < n; x++) { sum += parts(picture, q + (float2(x, y) + 0.5 - n * 0.5) * each / n); }
        }
        sum /= n * n;
        float alpha = sum.a;
        float3 lights = alpha > 0.001 ? sum.rgb / alpha : 0;

        float3 body = c.body.rgb, stripe = c.stripe.rgb;
        float wash = c.look.x, dim = c.look.y, beam = c.look.z;
        float edge = 0;
        if (wash >= 0) {
            // A wave from the top left to the bottom right, with a bright edge.
            float m = (wash * 760 - 90 - (q.x * 0.55 + q.y * 0.75) + 9 * sin(q.x * 0.05 + wash * 6)) / 26;
            if (m > 0) { body = c.newBody.rgb; stripe = c.newStripe.rgb; }
            if (m > -1 && m < 1.6) {
                float changes = any(c.body.rgb != c.newBody.rgb) ? lights.y : 0;
                changes += any(c.stripe.rgb != c.newStripe.rgb) ? lights.z : 0;
                edge = changes * 0.16;
            }
        }
        if (dim < 1 || beam > -100) {
            float z = (q.x - beam) / 74, h = beam > -100 ? exp(-z * z) : 0;
            lights.x *= dim + h * 1.5;
            lights.yz *= dim + h * 0.8;
        }

        float3 v = lights.x + lights.y * body + lights.z * stripe + edge;
        // Bright light rolls off softly, then sRGB.
        float3 x = v * 0.82;
        float3 y = min(1.0, x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14));
        float3 s = select(1.055 * pow(y, 1 / 2.4) - 0.055, 12.92 * y, y <= 0.0031308);

        float2 d = (q - float2(c.shadow.y, c.shadow.z)) / float2(150, 34);
        float ground = c.shadow.x * exp(-dot(d, d) * 1.6) * (1 - alpha);
        return float4(s * alpha, alpha + ground) * c.look.w;
    }
    """
}
