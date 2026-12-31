struct SceneUniforms {
    view_projection: mat4x4<f32>,
    light_view_projection: mat4x4<f32>,
    camera_position: vec4<f32>,
    sun_direction_intensity: vec4<f32>,
    sun_color: vec4<f32>,
};
struct InstanceData { model: mat4x4<f32>, tint_emissive: vec4<f32>, };
@group(0) @binding(0) var<uniform> scene: SceneUniforms;
@group(1) @binding(0) var albedo_map: texture_2d<f32>;
@group(1) @binding(1) var normal_map: texture_2d<f32>;
@group(1) @binding(2) var orm_map: texture_2d<f32>;
@group(1) @binding(3) var height_map: texture_2d<f32>;
@group(1) @binding(4) var material_sampler: sampler;
@group(1) @binding(5) var shadow_map: texture_depth_2d;
@group(1) @binding(6) var environment_map: texture_cube<f32>;
@group(1) @binding(7) var environment_sampler: sampler;

struct VertexInput {
    @location(0) position: vec3<f32>,
    @location(1) normal: vec3<f32>,
    @location(2) uv: vec2<f32>,
    @location(3) model_0: vec4<f32>,
    @location(4) model_1: vec4<f32>,
    @location(5) model_2: vec4<f32>,
    @location(6) model_3: vec4<f32>,
    @location(7) tint_emissive: vec4<f32>,
};
struct VertexOutput {
    @builtin(position) clip_position: vec4<f32>,
    @location(0) world_position: vec3<f32>,
    @location(1) world_normal: vec3<f32>,
    @location(2) uv: vec2<f32>,
    @location(3) shadow_position: vec4<f32>,
    @location(4) tint_emissive: vec4<f32>,
};
@vertex
fn vs_main(input: VertexInput) -> VertexOutput {
    let model = mat4x4<f32>(input.model_0,input.model_1,input.model_2,input.model_3);
    let world = model * vec4<f32>(input.position,1.0);
    let basis = mat3x3<f32>(normalize(model[0].xyz),normalize(model[1].xyz),normalize(model[2].xyz));
    var output: VertexOutput;
    output.clip_position = scene.view_projection * world;
    output.world_position = world.xyz;
    output.world_normal = normalize(basis * input.normal);
    output.uv = input.uv;
    output.shadow_position = scene.light_view_projection * world;
    output.tint_emissive = input.tint_emissive;
    return output;
}

fn fresnel_schlick(cos_theta: f32,f0: vec3<f32>) -> vec3<f32> {
    return f0+(vec3<f32>(1.0)-f0)*pow(1.0-clamp(cos_theta,0.0,1.0),5.0);
}
fn distribution_ggx(n: vec3<f32>,h: vec3<f32>,roughness: f32) -> f32 {
    let a=roughness*roughness;
    let a2=a*a;
    let ndh=max(dot(n,h),0.0);
    let denom=ndh*ndh*(a2-1.0)+1.0;
    return a2/max(3.14159265*denom*denom,0.000001);
}
fn geometry_schlick_ggx(ndv: f32,roughness: f32) -> f32 {
    let r=roughness+1.0;
    let k=(r*r)/8.0;
    return ndv/max(ndv*(1.0-k)+k,0.00001);
}
fn geometry_smith(n: vec3<f32>,v: vec3<f32>,l: vec3<f32>,roughness: f32) -> f32 {
    return geometry_schlick_ggx(max(dot(n,v),0.0),roughness)*geometry_schlick_ggx(max(dot(n,l),0.0),roughness);
}
fn pcf_shadow(shadow_position: vec4<f32>,normal: vec3<f32>,light: vec3<f32>) -> f32 {
    let ndc=shadow_position.xyz/shadow_position.w;
    let uv=ndc.xy*vec2<f32>(0.5,-0.5)+vec2<f32>(0.5);
    if(uv.x<0.0||uv.x>1.0||uv.y<0.0||uv.y>1.0||ndc.z<0.0||ndc.z>1.0){return 1.0;}
    let dimensions=textureDimensions(shadow_map);
    let texel=1.0/vec2<f32>(dimensions);
    let bias=max(0.0006,0.0035*(1.0-max(dot(normal,light),0.0)));
    var visible=0.0;
    for(var y=-2;y<=2;y+=1){
        for(var x=-2;x<=2;x+=1){
            let coord=clamp(uv+vec2<f32>(f32(x),f32(y))*texel,vec2<f32>(0.0),vec2<f32>(1.0));
            let pixel=min(vec2<i32>(coord*vec2<f32>(dimensions)),vec2<i32>(dimensions)-vec2<i32>(1));
            let stored=textureLoad(shadow_map,pixel,0);
            visible+=select(0.0,1.0,ndc.z-bias<=stored);
        }
    }
    return visible/25.0;
}
fn parallax_uv(uv_in: vec2<f32>,view_tangent: vec3<f32>) -> vec2<f32> {
    let steps=16;
    let layer_depth=1.0/f32(steps);
    let safe_z=max(abs(view_tangent.z),0.08);
    let delta=(view_tangent.xy/safe_z)*0.035/f32(steps);
    var uv=uv_in;
    var layer=0.0;
    var sampled=textureSampleLevel(height_map,material_sampler,uv,0.0).r;
    for(var i=0;i<steps;i+=1){
        if(layer>=sampled){break;}
        uv-=delta;
        layer+=layer_depth;
        sampled=textureSampleLevel(height_map,material_sampler,uv,0.0).r;
    }
    return uv;
}
fn aces_fitted(x: vec3<f32>) -> vec3<f32> {
    let a=2.51;
    let b=0.03;
    let c=2.43;
    let d=0.59;
    let e=0.14;
    return clamp((x*(a*x+b))/(x*(c*x+d)+e),vec3<f32>(0.0),vec3<f32>(1.0));
}
@fragment
fn fs_main(input: VertexOutput) -> @location(0) vec4<f32> {
    let n0=normalize(input.world_normal);
    let view=normalize(scene.camera_position.xyz-input.world_position);
    let tangent_reference=select(vec3<f32>(0.0,1.0,0.0),vec3<f32>(0.0,0.0,1.0),abs(n0.y)>0.95);
    let tangent=normalize(cross(tangent_reference,n0));
    let bitangent=normalize(cross(n0,tangent));
    let view_tangent=vec3<f32>(dot(view,tangent),dot(view,bitangent),dot(view,n0));
    let uv=parallax_uv(input.uv,view_tangent);
    let albedo=textureSample(albedo_map,material_sampler,uv).rgb*input.tint_emissive.rgb;
    let map_normal=textureSample(normal_map,material_sampler,uv).xyz*2.0-1.0;
    let n=normalize(tangent*map_normal.x+bitangent*map_normal.y+n0*map_normal.z);
    let orm=textureSample(orm_map,material_sampler,uv).rgb;
    let ao=orm.r;
    let roughness=clamp(orm.g,0.045,1.0);
    let metallic=clamp(orm.b,0.0,1.0);
    let light=normalize(-scene.sun_direction_intensity.xyz);
    let half_vector=normalize(view+light);
    let f0=mix(vec3<f32>(0.04),albedo,metallic);
    let f=fresnel_schlick(max(dot(half_vector,view),0.0),f0);
    let d=distribution_ggx(n,half_vector,roughness);
    let g=geometry_smith(n,view,light,roughness);
    let specular=(d*g*f)/max(4.0*max(dot(n,view),0.0)*max(dot(n,light),0.0),0.001);
    let kd=(vec3<f32>(1.0)-f)*(1.0-metallic);
    let ndl=max(dot(n,light),0.0);
    let shadow=pcf_shadow(input.shadow_position,n,light);
    let direct=(kd*albedo/3.14159265+specular)*scene.sun_color.rgb*scene.sun_direction_intensity.w*ndl*shadow;
    let diffuse_ibl=textureSampleLevel(environment_map,environment_sampler,n,5.0).rgb*albedo*kd;
    let reflection=reflect(-view,n);
    let specular_ibl=textureSampleLevel(environment_map,environment_sampler,reflection,roughness*8.0).rgb*f;
    let ambient=(diffuse_ibl+specular_ibl)*ao;
    let emissive=input.tint_emissive.w*albedo*2.8;
    let mapped=aces_fitted(direct+ambient+emissive);
    return vec4<f32>(pow(mapped,vec3<f32>(1.0/2.2)),1.0);
}
