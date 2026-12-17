#version 460
#extension GL_EXT_ray_tracing : require
layout(location = 0) rayPayloadInEXT vec3 radiance;
hitAttributeEXT vec2 barycentrics;
void main() {
    // Initial hit shading only; materials and multi-bounce lighting are future work.
    vec3 baseColor = vec3(0.35, 0.62, 0.82);
    radiance = baseColor * (0.25 + 0.75 * abs(barycentrics.x - barycentrics.y));
}
