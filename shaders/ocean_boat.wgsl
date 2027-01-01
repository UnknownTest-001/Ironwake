struct SceneUniforms {
    view_projection: mat4x4<f32>,
    boat: vec4<f32>,          // world position xyz, heading
    motion: vec4<f32>,        // pitch, roll, simulation time, wave scale
    camera: vec4<f32>,        // camera world position xyz, time of day
    sun: vec4<f32>,           // direction xyz, wind strength
    islands: array<vec4<f32>, 24>, // x, z, radius, peak height
    beacons: array<vec4<f32>, 10>, // x, y, z, active
};
@group(0) @binding(0) var<uniform> scene: SceneUniforms;

struct SkyOut {
    @builtin(position) clip: vec4<f32>,
    @location(0) uv: vec2<f32>,
};
@vertex
fn vs_sky(@builtin(vertex_index) index: u32) -> SkyOut {
    let points = array<vec2<f32>, 3>(
        vec2<f32>(-1.0, -1.0),
        vec2<f32>(3.0, -1.0),
        vec2<f32>(-1.0, 3.0)
    );
    var output: SkyOut;
    let p = points[index];
    output.clip = vec4<f32>(p, 1.0, 1.0);
    output.uv = p * 0.5 + vec2<f32>(0.5);
    return output;
}
@fragment
fn fs_sky(input: SkyOut) -> @location(0) vec4<f32> {
    let y = 1.0 - input.uv.y;
    let day = 0.52 + 0.48 * sin(scene.camera.w * 6.28318 - 1.1);
    let horizon = pow(clamp(1.0 - abs(y - 0.43) * 1.85, 0.0, 1.0), 1.7);
    let zenith = mix(vec3<f32>(0.006, 0.018, 0.045), vec3<f32>(0.10, 0.29, 0.46), day);
    let haze = mix(vec3<f32>(0.11, 0.15, 0.18), vec3<f32>(0.78, 0.57, 0.39), day);
    var color = mix(zenith, haze, horizon);
    let sun_position = vec2<f32>(0.72 + 0.035 * sin(scene.motion.z * 0.018), 0.34);
    let distance_to_sun = length(input.uv - sun_position);
    let glow = exp(-distance_to_sun * 18.0) * 0.42;
    let disc = 1.0 - smoothstep(0.012, 0.022, distance_to_sun);
    color += vec3<f32>(1.0, 0.69, 0.39) * (glow + disc * 2.0);
    let mapped = color / (color + vec3<f32>(1.0));
    return vec4<f32>(pow(max(mapped, vec3<f32>(0.0)), vec3<f32>(1.0/2.2)), 1.0);
}


struct OceanIn { @location(0) position: vec3<f32>, };
struct BoatIn {
    @location(0) position: vec3<f32>,
    @location(1) normal: vec3<f32>,
    @location(2) color: vec3<f32>,
};
struct SurfaceOut {
    @builtin(position) clip: vec4<f32>,
    @location(0) world: vec3<f32>,
    @location(1) normal: vec3<f32>,
    @location(2) terrain: f32,
};
struct BoatOut {
    @builtin(position) clip: vec4<f32>,
    @location(0) world: vec3<f32>,
    @location(1) normal: vec3<f32>,
    @location(2) color: vec3<f32>,
};

fn wave_displacement(p: vec2<f32>, time: f32, scale: f32) -> vec3<f32> {
    var d = vec3<f32>(0.0);
    let wavelengths = array<f32, 8>(68.0, 42.0, 26.0, 16.0, 9.5, 5.8, 3.5, 2.1);
    let amplitudes = array<f32, 8>(1.05, 0.72, 0.49, 0.32, 0.21, 0.14, 0.085, 0.052);
    for (var i = 0u; i < 8u; i += 1u) {
        let angle = 0.38 + f32(i) * 0.79 + 0.12 * sin(f32(i) * 9.17);
        let direction = normalize(vec2<f32>(cos(angle), sin(angle)));
        let k = 6.28318530718 / wavelengths[i];
        let phase = k * dot(direction, p) - sqrt(9.81 * k) * (0.62 + 0.08 * f32(i)) * time;
        let amplitude = amplitudes[i] * scale;
        let steepness = 0.48 / (1.0 + f32(i) * 0.16);
        d += vec3<f32>(
            steepness * amplitude * direction.x * cos(phase),
            amplitude * sin(phase),
            steepness * amplitude * direction.y * cos(phase)
        );
    }
    return d;
}

fn wave_normal(p: vec2<f32>, time: f32, scale: f32) -> vec3<f32> {
    var tangent_x = vec3<f32>(1.0, 0.0, 0.0);
    var tangent_z = vec3<f32>(0.0, 0.0, 1.0);
    let wavelengths = array<f32, 8>(68.0, 42.0, 26.0, 16.0, 9.5, 5.8, 3.5, 2.1);
    let amplitudes = array<f32, 8>(1.05, 0.72, 0.49, 0.32, 0.21, 0.14, 0.085, 0.052);
    for (var i = 0u; i < 8u; i += 1u) {
        let angle = 0.38 + f32(i) * 0.79 + 0.12 * sin(f32(i) * 9.17);
        let direction = normalize(vec2<f32>(cos(angle), sin(angle)));
        let k = 6.28318530718 / wavelengths[i];
        let phase = k * dot(direction, p) - sqrt(9.81 * k) * (0.62 + 0.08 * f32(i)) * time;
        let a = amplitudes[i] * scale;
        let q = 0.48 / (1.0 + f32(i) * 0.16);
        let sn = sin(phase);
        let cs = cos(phase);
        tangent_x += vec3<f32>(-q*a*k*direction.x*direction.x*sn, a*k*direction.x*cs, -q*a*k*direction.x*direction.y*sn);
        tangent_z += vec3<f32>(-q*a*k*direction.x*direction.y*sn, a*k*direction.y*cs, -q*a*k*direction.y*direction.y*sn);
    }
    return normalize(cross(tangent_z, tangent_x));
}

fn island_height(xz: vec2<f32>) -> f32 {
    var height = 0.0;
    for (var i = 0u; i < 24u; i += 1u) {
        let island = scene.islands[i];
        let delta = xz - island.xy;
        let angle = atan2(delta.y, delta.x);
        let radius = island.z * (1.0 + 0.13 * sin(angle * 5.0 + f32(i) * 2.17));
        let t = 1.0 - length(delta) / max(radius, 0.001);
        if (t > 0.0) {
            let shape = smoothstep(0.0, 1.0, t);
            let ridge = 0.76 + 0.24 * sin(delta.x * 0.043 + delta.y * 0.027 + f32(i));
            height = max(height, island.w * pow(shape, 0.85) * ridge);
        }
    }
    return height;
}

fn terrain_normal(xz: vec2<f32>) -> vec3<f32> {
    let e = 0.6;
    let h = island_height(xz);
    let hx = island_height(xz + vec2<f32>(e, 0.0));
    let hz = island_height(xz + vec2<f32>(0.0, e));
    return normalize(vec3<f32>(h - hx, e, h - hz));
}

@vertex
fn vs_ocean(input: OceanIn) -> SurfaceOut {
    let xz = scene.boat.xz + input.position.xz;
    let waves = wave_displacement(xz, scene.motion.z, scene.motion.w);
    let land = island_height(xz);
    let world_y = select(waves.y, land, land > waves.y);
    var output: SurfaceOut;
    output.world = vec3<f32>(select(xz.x + waves.x, xz.x, land > waves.y), world_y, select(xz.y + waves.z, xz.y, land > waves.y));
    output.normal = select(wave_normal(xz, scene.motion.z, scene.motion.w), terrain_normal(xz), land > waves.y);
    output.terrain = select(0.0, land, land > waves.y);
    output.clip = scene.view_projection * vec4<f32>(output.world, 1.0);
    return output;
}

fn sky_color(direction: vec3<f32>) -> vec3<f32> {
    let sun_dir = normalize(scene.sun.xyz);
    let sun = pow(max(dot(normalize(direction), sun_dir), 0.0), 420.0);
    let horizon = pow(1.0 - abs(direction.y), 2.0);
    let day = 0.52 + 0.48 * sin(scene.camera.w * 6.28318 - 1.1);
    let zenith = mix(vec3<f32>(0.012, 0.035, 0.075), vec3<f32>(0.12, 0.34, 0.52), day);
    let horizon_color = mix(vec3<f32>(0.12, 0.17, 0.19), vec3<f32>(0.76, 0.64, 0.47), day);
    return mix(zenith, horizon_color, horizon) + vec3<f32>(1.0, 0.72, 0.42) * sun * 2.4;
}

@fragment
fn fs_ocean(input: SurfaceOut) -> @location(0) vec4<f32> {
    if (input.terrain > 0.02) {
        let land = input.terrain;
        let slope = clamp(land / 30.0, 0.0, 1.0);
        let rock = mix(vec3<f32>(0.20, 0.23, 0.20), vec3<f32>(0.43, 0.39, 0.31), slope);
        let light = 0.32 + 0.68 * max(dot(normalize(input.normal), normalize(scene.sun.xyz)), 0.0);
        return vec4<f32>(rock * light, 1.0);
    }
    let n = normalize(input.normal);
    let view = normalize(scene.camera.xyz - input.world);
    let fresnel = 0.02 + 0.98 * pow(1.0 - max(dot(n, view), 0.0), 5.0);
    let reflection = sky_color(reflect(-view, n));
    let deep = vec3<f32>(0.006, 0.045, 0.065);
    let shallow = vec3<f32>(0.025, 0.19, 0.22);
    let distance_fade = clamp(length(input.world.xz - scene.boat.xz) / 900.0, 0.0, 1.0);
    var color = mix(shallow, deep, distance_fade * 0.72);
    color = mix(color, reflection, fresnel * 0.72);
    let sun_spec = pow(max(dot(reflect(-normalize(scene.sun.xyz), n), view), 0.0), 180.0);
    color += vec3<f32>(1.0, 0.82, 0.61) * sun_spec * 1.8;
    let crest = smoothstep(0.74, 0.93, 1.0 - n.y + scene.sun.w * 0.12);
    color = mix(color, vec3<f32>(0.66, 0.79, 0.77), crest * 0.28);
    let mapped = color / (color + vec3<f32>(1.0));
    return vec4<f32>(pow(max(mapped, vec3<f32>(0.0)), vec3<f32>(1.0/2.2)), 1.0);
}

fn rotate_boat(p: vec3<f32>) -> vec3<f32> {
    let pitch = scene.motion.x;
    let roll = scene.motion.y;
    let cp = cos(pitch);
    let sp = sin(pitch);
    let cr = cos(roll);
    let sr = sin(roll);
    let pitched = vec3<f32>(p.x, cp*p.y - sp*p.z, sp*p.y + cp*p.z);
    return vec3<f32>(cr*pitched.x - sr*pitched.y, sr*pitched.x + cr*pitched.y, pitched.z);
}

@vertex
fn vs_boat(input: BoatIn) -> BoatOut {
    let p = rotate_boat(input.position);
    let n = rotate_boat(input.normal);
    let heading = scene.boat.w;
    let right = vec3<f32>(cos(heading), 0.0, sin(heading));
    let forward = vec3<f32>(sin(heading), 0.0, -cos(heading));
    let world = scene.boat.xyz + right*p.x + vec3<f32>(0.0, p.y - 0.70, 0.0) + forward*p.z;
    let world_normal = normalize(right*n.x + vec3<f32>(0.0, n.y, 0.0) + forward*n.z);
    var output: BoatOut;
    output.world = world;
    output.normal = world_normal;
    output.color = input.color;
    output.clip = scene.view_projection * vec4<f32>(world, 1.0);
    return output;
}

@fragment
fn fs_boat(input: BoatOut) -> @location(0) vec4<f32> {
    let n = normalize(input.normal);
    let view = normalize(scene.camera.xyz - input.world);
    let light = normalize(scene.sun.xyz);
    let diffuse = 0.26 + 0.74 * max(dot(n, light), 0.0);
    let half_vector = normalize(light + view);
    let specular = pow(max(dot(n, half_vector), 0.0), 52.0) * 0.16;
    let rim = pow(1.0 - max(dot(n, view), 0.0), 3.0) * 0.10;
    let lit = input.color * diffuse + vec3<f32>(specular + rim);
    return vec4<f32>(lit, 1.0);
}


@vertex
fn vs_beacon(input: BoatIn) -> BoatOut {
    var output: BoatOut;
    output.world = input.position;
    output.normal = normalize(input.normal);
    output.color = input.color;
    output.clip = scene.view_projection * vec4<f32>(input.position, 1.0);
    return output;
}

@fragment
fn fs_beacon(input: BoatOut) -> @location(0) vec4<f32> {
    let n = normalize(input.normal);
    let light = 0.35 + 0.65 * max(dot(n, normalize(scene.sun.xyz)), 0.0);
    let pulse = 0.82 + 0.18 * sin(scene.motion.z * 3.2 + input.world.y);
    let emission = input.color * pulse;
    return vec4<f32>(emission + input.color * light * 0.35, 1.0);
}
