
struct SceneUniforms {
    resolution_time_score: vec4<f32>,
    boat: vec4<f32>,
    camera: vec4<f32>,
    environment: vec4<f32>,
    islands: array<vec4<f32>, 24>,
    beacons: array<vec4<f32>, 10>,
};
@group(0) @binding(0) var<uniform> scene: SceneUniforms;

struct VertexOut {
    @builtin(position) position: vec4<f32>,
    @location(0) uv: vec2<f32>,
};
@vertex
fn vs_main(@builtin(vertex_index) index: u32) -> VertexOut {
    var positions = array<vec2<f32>, 3>(
        vec2<f32>(-1.0, -1.0),
        vec2<f32>(3.0, -1.0),
        vec2<f32>(-1.0, 3.0)
    );
    var out: VertexOut;
    let p = positions[index];
    out.position = vec4<f32>(p, 0.0, 1.0);
    out.uv = p * 0.5 + vec2<f32>(0.5);
    return out;
}

struct Wave {
    direction: vec2<f32>,
    amplitude: f32,
    wavelength: f32,
    speed: f32,
    steepness: f32,
};

fn wave_at(index: u32) -> Wave {
    let wavelengths = array<f32, 8>(64.0, 38.0, 23.0, 14.0, 8.5, 5.2, 3.1, 1.8);
    let amplitudes = array<f32, 8>(1.10, 0.72, 0.46, 0.30, 0.19, 0.12, 0.075, 0.045);
    let angle = 0.42 + 0.78 * f32(index) + 0.11 * sin(f32(index) * 9.17);
    return Wave(
        normalize(vec2<f32>(cos(angle), sin(angle))),
        amplitudes[index],
        wavelengths[index],
        0.65 + 0.12 * f32(index),
        0.42 / (1.0 + f32(index) * 0.18)
    );
}

fn gerstner_displacement(p: vec2<f32>, time: f32, scale: f32) -> vec3<f32> {
    var displacement = vec3<f32>(0.0);
    for (var i = 0u; i < 8u; i += 1u) {
        let wave = wave_at(i);
        let k = 6.28318530718 / wave.wavelength;
        let phase = k * dot(wave.direction, p) - wave.speed * sqrt(9.81 * k) * time;
        let a = wave.amplitude * scale;
        displacement += vec3<f32>(
            wave.steepness * a * wave.direction.x * cos(phase),
            a * sin(phase),
            wave.steepness * a * wave.direction.y * cos(phase)
        );
    }
    return displacement;
}
fn gerstner_normal(p: vec2<f32>, time: f32, scale: f32) -> vec3<f32> {
    var d_x = 0.0;
    var d_z = 0.0;
    for (var i = 0u; i < 8u; i += 1u) {
        let wave = wave_at(i);
        let k = 6.28318530718 / wave.wavelength;
        let phase = k * dot(wave.direction, p) - wave.speed * sqrt(9.81 * k) * time;
        let slope = wave.amplitude * scale * k * cos(phase);
        d_x += slope * wave.direction.x;
        d_z += slope * wave.direction.y;
    }
    return normalize(vec3<f32>(-d_x, 1.0, -d_z));
}

fn hash3(p: vec3<f32>) -> f32 {
    return fract(sin(dot(p, vec3<f32>(127.1, 311.7, 74.7))) * 43758.5453123);
}
fn noise3(p: vec3<f32>) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    let a = mix(hash3(i), hash3(i + vec3<f32>(1,0,0)), u.x);
    let b = mix(hash3(i + vec3<f32>(0,1,0)), hash3(i + vec3<f32>(1,1,0)), u.x);
    let c = mix(hash3(i + vec3<f32>(0,0,1)), hash3(i + vec3<f32>(1,0,1)), u.x);
    let d = mix(hash3(i + vec3<f32>(0,1,1)), hash3(i + vec3<f32>(1,1,1)), u.x);
    return mix(mix(a,b,u.y),mix(c,d,u.y),u.z) * 2.0 - 1.0;
}
fn fbm3(p_in: vec3<f32>) -> f32 {
    var p = p_in;
    var amplitude = 0.5;
    var sum = 0.0;
    var weight = 0.0;
    for (var i = 0; i < 5; i += 1) {
        sum += noise3(p) * amplitude;
        weight += amplitude;
        p *= 2.03;
        amplitude *= 0.5;
    }
    return sum / weight;
}

fn sky_color(direction: vec3<f32>, time_of_day: f32) -> vec3<f32> {
    let sun_direction = normalize(vec3<f32>(-0.38, 0.46, -0.80));
    let mu = max(dot(direction, sun_direction), 0.0);
    let horizon = pow(1.0 - abs(direction.y), 1.45);
    let zenith = pow(max(direction.y, 0.0), 0.62);
    let rayleigh = vec3<f32>(0.24, 0.42, 0.72) * (0.75 + 0.55 * mu * mu);
    let mie = vec3<f32>(1.0, 0.75, 0.48) * (pow(mu, 48.0) * 0.8 + pow(mu, 300.0) * 4.0);
    let clouds = smoothstep(0.10, 0.45, fbm3(direction * 5.0 + vec3<f32>(0.0, 0.0, time_of_day * 0.2)));
    let cloud_color = vec3<f32>(0.62, 0.68, 0.70) * clouds * max(0.0, 1.0 - abs(direction.y) * 0.45);
    let dusk = 0.65 + 0.35 * sin(time_of_day * 6.28318 - 1.2);
    return max(vec3<f32>(0.0), rayleigh * (0.55 + horizon * 0.9 + zenith * 0.25) + mie + cloud_color) * dusk;
}

fn island_height(xz: vec2<f32>) -> f32 {
    var height = 0.0;
    for (var i = 0u; i < 24u; i += 1u) {
        let island = scene.islands[i];
        let delta = xz - island.xy;
        let angle = atan2(delta.y, delta.x);
        let radius = island.z * (1.0 + 0.13 * sin(angle * 5.0 + f32(i) * 2.17));
        let distance = length(delta);
        let normalized = 1.0 - distance / max(radius, 0.001);
        if (normalized > 0.0) {
            let shape = smoothstep(0.0, 1.0, normalized);
            let ridge = 0.76 + 0.24 * sin(delta.x * 0.043 + delta.y * 0.027 + f32(i));
            height = max(height, island.w * pow(shape, 0.85) * ridge);
        }
    }
    return height;
}

fn surface_normal(xz: vec2<f32>, time: f32, scale: f32) -> vec3<f32> {
    let epsilon = 0.16;
    let h0 = gerstner_displacement(xz, time, scale).y;
    let hx = gerstner_displacement(xz + vec2<f32>(epsilon,0), time, scale).y;
    let hz = gerstner_displacement(xz + vec2<f32>(0,epsilon), time, scale).y;
    return normalize(vec3<f32>(h0-hx, epsilon, h0-hz));
}
fn sd_box(p: vec3<f32>, b: vec3<f32>) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3<f32>(0.0))) + min(max(q.x, max(q.y,q.z)),0.0);
}
fn boat_local(world_position: vec3<f32>) -> vec3<f32> {
    let heading = scene.camera.x;
    let forward = vec2<f32>(sin(heading), -cos(heading));
    let right = vec2<f32>(forward.y, -forward.x);
    let delta = world_position.xz - scene.boat.xz;
    var local = vec3<f32>(dot(delta,right),world_position.y-(scene.boat.y+0.16),dot(delta,forward));
    let roll = scene.camera.w;
    let pitch = scene.boat.w;
    let cr = cos(roll);
    let sr = sin(roll);
    local = vec3<f32>(cr*local.x+sr*local.y,-sr*local.x+cr*local.y,local.z);
    let cp = cos(pitch);
    let sp = sin(pitch);
    local = vec3<f32>(local.x,cp*local.y+sp*local.z,-sp*local.y+cp*local.z);
    return local;
}
fn boat_distance(world_position: vec3<f32>) -> f32 {
    let local = boat_local(world_position);
    let hull = sd_box(local,vec3<f32>(1.95,0.42,5.15));
    let deck = sd_box(local-vec3<f32>(0.0,0.42,0.0),vec3<f32>(1.48,0.12,3.85));
    let mast = sd_box(local-vec3<f32>(0.0,3.0,-0.35),vec3<f32>(0.10,3.0,0.12));
    let sail_y = local.y-3.05;
    let sail_width = max(0.08,1.95*(1.0-(local.y-0.68)/4.95));
    let sail = max(abs(local.x)-sail_width,max(abs(sail_y)-2.45,abs(local.z+0.42)-0.075));
    let bow_rail = sd_box(local-vec3<f32>(0.0,0.72,4.55),vec3<f32>(1.5,0.07,0.10));
    return min(min(hull,deck),min(min(mast,sail),bow_rail));
}
fn boat_normal(world_position: vec3<f32>) -> vec3<f32> {
    let e = 0.035;
    return normalize(vec3<f32>(
        boat_distance(world_position+vec3<f32>(e,0,0))-boat_distance(world_position-vec3<f32>(e,0,0)),
        boat_distance(world_position+vec3<f32>(0,e,0))-boat_distance(world_position-vec3<f32>(0,e,0)),
        boat_distance(world_position+vec3<f32>(0,0,e))-boat_distance(world_position-vec3<f32>(0,0,e))
    ));
}
fn boat_surface_color(world_position: vec3<f32>, normal: vec3<f32>, view: vec3<f32>, sun: vec3<f32>) -> vec3<f32> {
    let local = boat_local(world_position);
    var base = vec3<f32>(0.19,0.145,0.105);
    if(local.y>0.75) { base=vec3<f32>(0.78,0.74,0.64); }
    if(local.y>0.82 && abs(local.x)<0.17 && local.y<5.9) { base=vec3<f32>(0.34,0.29,0.21); }
    let diffuse = 0.27+0.73*max(dot(normal,sun),0.0);
    let specular = pow(max(dot(reflect(-sun,normal),view),0.0),42.0)*0.13;
    return base*diffuse+vec3<f32>(specular);
}

fn fresnel_schlick(cos_theta: f32, f0: vec3<f32>) -> vec3<f32> {
    return f0 + (vec3<f32>(1.0) - f0) * pow(1.0 - clamp(cos_theta, 0.0, 1.0), 5.0);
}

@fragment
fn fs_main(input: VertexOut) -> @location(0) vec4<f32> {
    let resolution = max(scene.resolution_time_score.xy, vec2<f32>(1.0));
    let time = scene.resolution_time_score.z;
    let uv = input.uv;
    let aspect = resolution.x / resolution.y;
    let boat_position = scene.boat.xyz;
    let yaw = scene.camera.x + scene.camera.y;
    let pitch = scene.camera.z;
    let forward = normalize(vec3<f32>(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)));
    let right = normalize(cross(forward, vec3<f32>(0.0, 1.0, 0.0)));
    let up = normalize(cross(right, forward));
    let camera_position = boat_position - forward * 25.0 + vec3<f32>(0.0, 10.0, 0.0);
    let screen = vec2<f32>((uv.x * 2.0 - 1.0) * aspect, 1.0 - uv.y * 2.0);
    let ray = normalize(forward * 1.35 + right * screen.x + up * screen.y);

    let sun_direction = normalize(vec3<f32>(-0.38,0.46,-0.80));
    var sky = sky_color(ray, scene.environment.y);
    var color = sky;

    if (ray.y < -0.015) {
        var distance = max(0.0, -camera_position.y / ray.y);
        distance = max(distance, 0.1);
        var world_position = camera_position + ray * distance;
        for (var refine = 0; refine < 4; refine += 1) {
            let wave = gerstner_displacement(world_position.xz, time, scene.environment.x);
            let surface_y = wave.y;
            distance = max(0.0, (surface_y - camera_position.y) / ray.y);
            world_position = camera_position + ray * distance;
        }
        var boat_t = 0.0;
        var boat_hit = false;
        for (var march = 0; march < 96; march += 1) {
            if (boat_t > min(distance, 76.0)) { break; }
            let boat_point = camera_position + ray * boat_t;
            let boat_d = boat_distance(boat_point);
            if (boat_d < 0.055) {
                boat_hit = true;
                break;
            }
            boat_t += clamp(boat_d * 0.82, 0.10, 2.8);
        }
        if (boat_hit && boat_t < distance) {
            let boat_point = camera_position + ray * boat_t;
            let n = boat_normal(boat_point);
            let v = normalize(camera_position - boat_point);
            color = boat_surface_color(boat_point,n,v,sun_direction);
        } else {
        let terrain_y = island_height(world_position.xz);
        var terrain_distance = 100000.0;
        if (terrain_y > 0.2) {
            let step = max(0.15, (world_position.y - terrain_y) / max(abs(ray.y), 0.03));
            terrain_distance = distance - step;
        }
        if (terrain_y > world_position.y && terrain_distance >= 0.0) {
            let terrain_color = mix(vec3<f32>(0.22,0.24,0.19),vec3<f32>(0.45,0.40,0.30),smoothstep(0.0,18.0,terrain_y));
            let light = 0.35 + 0.65 * max(dot(normalize(vec3<f32>(-0.4,0.8,-0.3)),sun_direction),0.0);
            color = terrain_color * light;
        } else {
            let normal = surface_normal(world_position.xz, time, scene.environment.x);
            let view = normalize(camera_position - world_position);
            let fresnel = fresnel_schlick(max(dot(normal,view),0.0),vec3<f32>(0.018,0.045,0.055));
            let reflection_direction = reflect(-view,normal);
            let reflected = sky_color(reflection_direction,scene.environment.y);
            let micro = fbm3(vec3<f32>(world_position.xz*0.13,time*0.12));
            let ripple = normalize(normal + vec3<f32>(micro*0.055,0.0,noise3(vec3<f32>(world_position.zx*0.18,time*0.14))*0.055));
            let sun_spec = pow(max(dot(reflect(-sun_direction,ripple),view),0.0),mix(140.0,18.0,1.0-ripple.y))*vec3<f32>(1.0,0.82,0.58);
            let depth = max(0.0, 3.5 + world_position.y);
            let absorption = exp(-vec3<f32>(0.055,0.023,0.010)*depth);
            let deep_water = vec3<f32>(0.009,0.075,0.095)*absorption;
            let foam_band = smoothstep(0.18,0.36,1.0-normal.y + fbm3(vec3<f32>(world_position.xz*0.22,time*0.3))*0.10);
            let foam = vec3<f32>(0.78,0.84,0.82)*foam_band;
            color = mix(deep_water + vec3<f32>(0.035,0.17,0.20)*(1.0-absorption),reflected,fresnel);
            color += sun_spec * 0.28 + foam * 0.55;
            for (var b=0u;b<10u;b+=1u) {
                let beacon=scene.beacons[b];
                if (beacon.w>0.5) {
                    let d=length(world_position.xz-beacon.xz);
                    let glow=exp(-d*0.11)*(0.55+0.45*sin(time*2.8+f32(b)*1.7));
                    color += vec3<f32>(0.05,0.62,0.72)*glow*0.38;
                }
            }
        }
        }
    }
    color = color / (color + vec3<f32>(1.0));
    color = pow(max(color,vec3<f32>(0.0)),vec3<f32>(1.0/2.2));
    return vec4<f32>(color,1.0);
}
