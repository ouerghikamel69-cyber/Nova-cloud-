#version 460
#extension GL_EXT_ray_tracing : require
layout(location = 0) rayPayloadInEXT vec3 radiance;
hitAttributeEXT vec2 barycentrics;

// Prototype material response for the NOVA-owned Vulkan RT renderer.
// Real geometric normals, vertex attributes, texture descriptors, and
// material buffers must be supplied by the future acceleration-structure path.
void main() {
    vec3 baseColor = mix(vec3(0.035, 0.42, 0.72),
                         vec3(0.78, 0.34, 0.92),
                         clamp(barycentrics.x * 0.7 + barycentrics.y * 0.3,
                               0.0, 1.0));
    vec3 normal = normalize(vec3(
        (barycentrics.x - 0.333) * 1.8,
        (barycentrics.y - 0.333) * 1.8,
        1.0
    ));
    if (gl_HitKindEXT == gl_HitKindBackFacingTriangleEXT) {
        normal = -normal;
    }
    vec3 lightDir = normalize(vec3(-0.45, 0.82, 0.36));
    vec3 viewDir = normalize(-gl_WorldRayDirectionEXT);
    vec3 halfDir = normalize(lightDir + viewDir);
    float diffuse = max(dot(normal, lightDir), 0.0);
    float specular = pow(max(dot(normal, halfDir), 0.0), 48.0);
    float fresnel = pow(1.0 - max(dot(normal, viewDir), 0.0), 5.0);
    vec3 ambient = baseColor * 0.12;
    vec3 direct = baseColor * diffuse * 0.78;
    vec3 highlights = vec3(0.72, 0.88, 1.0) * specular * 0.42;
    vec3 rim = vec3(0.12, 0.62, 0.95) * fresnel * 0.24;
    radiance = ambient + direct + highlights + rim;
}
