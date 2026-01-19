//
//  DomeShaders.metal
//  Nienow
//
//  Created by Luciano Sclovsky on 15/01/26.
//

#include <metal_stdlib>
using namespace metal;

// Deve bater com DomeVertex (Swift): position (float2) + uv (float2)
struct DomeVertexIn {
    float2 position;
    float2 uv;
};

struct DomeVertexOut {
    float4 position [[position]];
    float2 uv;
};

vertex DomeVertexOut domeVertex(const device DomeVertexIn* vtx [[buffer(0)]],
                                uint vid [[vertex_id]]) {
    DomeVertexOut out;
    out.position = float4(vtx[vid].position, 0.0, 1.0);
    out.uv = vtx[vid].uv;
    return out;
}

fragment float4 domeFragment(DomeVertexOut in [[stage_in]],
                             texture2d<float> tex [[texture(0)]],
                             sampler samp [[sampler(0)]]) {
    return tex.sample(samp, in.uv);
}
