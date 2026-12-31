
struct PostParams { resolution_focus_near_far: vec4<f32>, };
@group(0) @binding(0) var<uniform> params: PostParams;
@group(0) @binding(1) var scene_color: texture_2d<f32>;
@group(0) @binding(2) var ambient_occlusion: texture_2d<f32>;
@group(0) @binding(3) var bloom_texture: texture_2d<f32>;
@group(0) @binding(4) var depth_texture: texture_2d<f32>;
@group(0) @binding(5) var linear_sampler: sampler;
struct Out { @builtin(position) position: vec4<f32>, @location(0) uv: vec2<f32>, };
@vertex
fn vs_main(@builtin(vertex_index) i:u32)->Out{
    var p=array<vec2<f32>,3>(vec2<f32>(-1,-1),vec2<f32>(3,-1),vec2<f32>(-1,3));
    var o:Out;o.position=vec4<f32>(p[i],0,1);o.uv=p[i]*0.5+vec2<f32>(0.5);return o;
}
fn aces(x:vec3<f32>)->vec3<f32>{
    let a=2.51;let b=0.03;let c=2.43;let d=0.59;let e=0.14;
    return clamp((x*(a*x+b))/(x*(c*x+d)+e),vec3<f32>(0.0),vec3<f32>(1.0));
}
@fragment
fn fs_main(in:Out)->@location(0) vec4<f32>{
    let center=textureSample(scene_color,linear_sampler,in.uv).rgb;
    let depth=textureSample(depth_texture,linear_sampler,in.uv).r;
    let coc=clamp(abs(depth-params.resolution_focus_near_far.z)*params.resolution_focus_near_far.w,0.0,7.0);
    var blur=vec3<f32>(0.0);
    var total=0.0;
    let golden=2.39996323;
    for(var i=0;i<16;i+=1){
        let fi=f32(i)+0.5;
        let radius=sqrt(fi/16.0)*coc;
        let angle=fi*golden;
        let offset=vec2<f32>(cos(angle),sin(angle))*radius/params.resolution_focus_near_far.xy;
        let sample_depth=textureSample(depth_texture,linear_sampler,in.uv+offset).r;
        let depth_weight=exp(-abs(sample_depth-depth)*75.0);
        blur+=textureSample(scene_color,linear_sampler,in.uv+offset).rgb*depth_weight;
        total+=depth_weight;
    }
    let dof=mix(center,blur/max(total,0.0001),smoothstep(0.0,3.0,coc));
    let ao=textureSample(ambient_occlusion,linear_sampler,in.uv).r;
    let bloom=textureSample(bloom_texture,linear_sampler,in.uv).rgb;
    let hdr=dof*ao+bloom*0.85;
    let mapped=aces(hdr);
    return vec4<f32>(pow(mapped,vec3<f32>(1.0/2.2)),1.0);
}
