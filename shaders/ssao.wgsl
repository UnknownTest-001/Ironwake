
struct AoUniforms { size_radius_bias_strength: vec4<f32>, };
@group(0) @binding(0) var<uniform> params: AoUniforms;
@group(0) @binding(1) var depth_tex: texture_2d<f32>;
@group(0) @binding(2) var normal_tex: texture_2d<f32>;
@group(0) @binding(3) var noise_tex: texture_2d<f32>;
@group(0) @binding(4) var nearest_sampler: sampler;

struct Out { @builtin(position) position: vec4<f32>, @location(0) uv: vec2<f32>, };
@vertex
fn vs_main(@builtin(vertex_index) i:u32)->Out {
    var p=array<vec2<f32>,3>(vec2<f32>(-1,-1),vec2<f32>(3,-1),vec2<f32>(-1,3));
    var o:Out;o.position=vec4<f32>(p[i],0,1);o.uv=p[i]*0.5+vec2<f32>(0.5);return o;
}
fn reconstruct(uv:vec2<f32>,depth:f32)->vec3<f32>{
    let ndc=vec4<f32>(uv.x*2.0-1.0,1.0-uv.y*2.0,depth,1.0);
    return ndc.xyz/max(ndc.w,0.0001);
}
@fragment
fn fs_main(in:Out)->@location(0) vec4<f32>{
    let dims=vec2<i32>(params.size_radius_bias_strength.xy);
    let coord=clamp(vec2<i32>(in.uv*vec2<f32>(dims)),vec2<i32>(0),dims-vec2<i32>(1));
    let depth=textureLoad(depth_tex,coord,0).r;
    let center= reconstruct(in.uv,depth);
    let normal=normalize(textureLoad(normal_tex,coord,0).xyz*2.0-1.0);
    let noise=textureLoad(noise_tex,coord%vec2<i32>(4),0).xyz*2.0-1.0;
    let tangent=normalize(noise-normal*dot(noise,normal));
    let bitangent=cross(normal,tangent);
    let kernel=array<vec3<f32>,16>(
        vec3<f32>(0.18,0.12,0.11),vec3<f32>(-0.25,0.18,0.16),vec3<f32>(0.14,-0.31,0.22),vec3<f32>(-0.35,-0.20,0.19),
        vec3<f32>(0.44,0.11,0.26),vec3<f32>(-0.45,0.28,0.34),vec3<f32>(0.30,-0.48,0.42),vec3<f32>(-0.36,-0.44,0.48),
        vec3<f32>(0.68,0.16,0.51),vec3<f32>(-0.61,0.39,0.54),vec3<f32>(0.43,-0.62,0.62),vec3<f32>(-0.51,-0.56,0.67),
        vec3<f32>(0.83,0.42,0.74),vec3<f32>(-0.82,0.33,0.76),vec3<f32>(0.22,-0.84,0.82),vec3<f32>(-0.27,-0.76,0.85)
    );
    var occlusion=0.0;
    for(var i=0;i<16;i+=1){
        let sample_dir=tangent*kernel[i].x+bitangent*kernel[i].y+normal*abs(kernel[i].z);
        let sample_position=center+sample_dir*params.size_radius_bias_strength.z;
        let sample_uv=in.uv+sample_dir.xy*params.size_radius_bias_strength.z/params.size_radius_bias_strength.xy;
        let sample_depth=textureSampleLevel(depth_tex,nearest_sampler,sample_uv,0.0).r;
        let scene_position=reconstruct(sample_uv,sample_depth);
        let range_weight=smoothstep(0.0,1.0,params.size_radius_bias_strength.z/max(abs(center.z-scene_position.z),0.0001));
        occlusion+=select(0.0,1.0,scene_position.z>=sample_position.z+params.size_radius_bias_strength.w)*range_weight;
    }
    let ao=clamp(1.0-occlusion/16.0*params.size_radius_bias_strength.w*3.0,0.0,1.0);
    var bilateral=0.0;
    var weight_sum=0.0;
    for(var y=-2;y<=1;y+=1){for(var x=-2;x<=1;x+=1){
        let q=clamp(coord+vec2<i32>(x,y),vec2<i32>(0),dims-vec2<i32>(1));
        let q_depth=textureLoad(depth_tex,q,0).r;
        let q_normal=normalize(textureLoad(normal_tex,q,0).xyz*2.0-1.0);
        let w=exp(-abs(depth-q_depth)*65.0)*pow(max(dot(normal,q_normal),0.0),8.0);
        bilateral+=textureLoad(noise_tex,q%vec2<i32>(4),0).a*w+ao*w;
        weight_sum+=w;
    }}
    let filtered=mix(ao,bilateral/max(weight_sum,0.0001),0.12);
    return vec4<f32>(vec3<f32>(clamp(filtered,0.0,1.0)),1.0);
}
