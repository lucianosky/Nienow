//
//  DomeShaders.metal
//  Nienow
//
//  Created by Luciano Sclovsky on 15/01/26.
//

#include <metal_stdlib>
using namespace metal;

struct DomeVertexIn {
    float2 position;   // NDC
    float2 uv;         // 0..1
    float2 circleUV;   // 0..1 (para máscara circular)
};

struct DomeVertexOut {
    float4 position [[position]];
    float2 uv;
    float2 circleUV;
};

vertex DomeVertexOut domeVertex(const device DomeVertexIn* vtx [[buffer(0)]],
                                uint vid [[vertex_id]]) {
    DomeVertexOut out;
    out.position = float4(vtx[vid].position, 0.0, 1.0);
    out.uv = vtx[vid].uv;
    out.circleUV = vtx[vid].circleUV;
    return out;
}

fragment float4 domeFragment(DomeVertexOut in [[stage_in]],
                             texture2d<float> tex [[texture(0)]],
                             sampler samp [[sampler(0)]]) {

    // máscara: círculo inscrito no quadrado menor
    float2 c = in.circleUV * 2.0 - 1.0; // -1..1
    float r2 = dot(c, c);
    if (r2 > 1.0) {
        discard_fragment();
    }

    return tex.sample(samp, in.uv);
}
