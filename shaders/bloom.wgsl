
struct BloomParams { texel_threshold_direction: vec4<f32>, };
@group(0) @binding(0) var<uniform> params: BloomParams;
@group(0) @binding(1) var source_texture: texture_2d<f32>;
@group(0) @binding(2) var source_sampler: sampler;
struct Out { @builtin(position) position: vec4<f32>, @location(0) uv: vec2<f32>, };
@vertex
fn vs_main(@builtin(vertex_index) i:u32)->Out{
    var p=array<vec2<f32>,3>(vec2<f32>(-1,-1),vec2<f32>(3,-1),vec2<f32>(-1,3));
    var o:Out;o.position=vec4<f32>(p[i],0,1);o.uv=p[i]*0.5+vec2<f32>(0.5);return o;
}
@fragment
fn fs_main(in:Out)->@location(0) vec4<f32>{
    let step= params.texel_threshold_direction.xy*params.texel_threshold_direction.w;
    let c=textureSample(source_texture,source_sampler,in.uv);
    if(params.texel_threshold_direction.z>0.5){
        let luminance=dot(c.rgb,vec3<f32>(0.2126,0.7152,0.0722));
        return vec4<f32>(select(vec3<f32>(0.0),c.rgb,luminance>1.1),1.0);
    }
    let a=textureSample(source_texture,source_sampler,in.uv+vec2<f32>(-step.x,-step.y));
    let b=textureSample(source_texture,source_sampler,in.uv+vec2<f32>( step.x,-step.y));
    let d=textureSample(source_texture,source_sampler,in.uv+vec2<f32>(-step.x, step.y));
    let e=textureSample(source_texture,source_sampler,in.uv+vec2<f32>( step.x, step.y));
    let center=textureSample(source_texture,source_sampler,in.uv);
    return (center*0.5+(a+b+d+e)*0.125);
}
