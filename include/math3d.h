#ifndef IRONWAKE_MATH3D_H
#define IRONWAKE_MATH3D_H
#include <stdbool.h>
typedef struct { float x, y; } Vec2;
typedef struct { float x, y, z; } Vec3;
typedef struct { float x, y, z, w; } Vec4;
typedef struct { float m[16]; } Mat4;
typedef struct { Vec3 normal; float distance; } Plane;
typedef struct { Plane planes[6]; } Frustum;
Vec2 vec2_make(float x,float y); Vec2 vec2_add(Vec2 a,Vec2 b); Vec2 vec2_sub(Vec2 a,Vec2 b); Vec2 vec2_scale(Vec2 v,float s); float vec2_dot(Vec2 a,Vec2 b); float vec2_length(Vec2 v); Vec2 vec2_normalize(Vec2 v);
Vec3 vec3_make(float x,float y,float z); Vec3 vec3_add(Vec3 a,Vec3 b); Vec3 vec3_sub(Vec3 a,Vec3 b); Vec3 vec3_scale(Vec3 v,float s); Vec3 vec3_mul(Vec3 a,Vec3 b); float vec3_dot(Vec3 a,Vec3 b); Vec3 vec3_cross(Vec3 a,Vec3 b); float vec3_length(Vec3 v); Vec3 vec3_normalize(Vec3 v); Vec3 vec3_lerp(Vec3 a,Vec3 b,float t);
Mat4 mat4_identity(void); Mat4 mat4_mul(Mat4 a,Mat4 b); Mat4 mat4_translate(Vec3 t); Mat4 mat4_scale(Vec3 s); Mat4 mat4_rotate_y(float radians); Mat4 mat4_perspective_rh(float fov_y,float aspect,float near_z,float far_z); Mat4 mat4_look_at_rh(Vec3 eye,Vec3 target,Vec3 up); Vec4 mat4_transform_vec4(Mat4 m,Vec4 v); Vec3 mat4_transform_point(Mat4 m,Vec3 p); Frustum frustum_from_view_projection(Mat4 m); bool frustum_sphere_visible(const Frustum *f,Vec3 center,float radius); float math3d_clampf(float v,float lo,float hi); float math3d_lerpf(float a,float b,float t);
#endif
