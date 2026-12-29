#if !defined INCLUDE_LIGHTING_LPV_FLOODFILL
#define INCLUDE_LIGHTING_LPV_FLOODFILL

#include "voxelization.glsl"

#if COLORED_LIGHTS_SHADOWS > 0
#include "light_source.glsl"
#endif

bool is_emitter(uint block_id) { return 32u <= block_id && block_id < 80u; }

bool is_translucent(uint block_id) { return 81u <= block_id && block_id < 97u; }

vec3 get_emitted_light(uint block_id) {
    if (is_emitter(block_id)) {
        return texelFetch(light_data_sampler, ivec2(int(block_id) - 32, 0), 0)
            .rgb;
    } else {
        return vec3(0.0);
    }
}

vec3 get_tint(uint block_id, bool is_transparent) {
    if (is_translucent(block_id)) {
        return texelFetch(light_data_sampler, ivec2(int(block_id) - 81, 1), 0)
            .rgb;
    } else {
        return vec3(is_transparent);
    }
}

ivec3 clamp_to_voxel_volume(ivec3 pos) {
    return clamp(pos, ivec3(0), voxel_volume_size - 1);
}

// Light handed over by the six neighbors of `pos` in last frame's volume.
// light_source: packed offset from the voxel to the light source that lights
// it most (see light_source.glsl), 0 without block light shadows
vec3 gather_light(
    sampler3D light_sampler,
    ivec3 pos,
    out float light_source
) {
    const ivec3[6] face_offsets = ivec3[6](
        ivec3(1, 0, 0),
        ivec3(0, 1, 0),
        ivec3(0, 0, 1),
        ivec3(-1, 0, 0),
        ivec3(0, -1, 0),
        ivec3(0, 0, -1)
    );

    light_source = 0.0;

    if (clamp_to_voxel_volume(pos) != pos) {
        return vec3(0.0);
    }

    const float center_weight = 1.05;

    vec3 center_light = texelFetch(light_sampler, pos, 0).rgb;
    vec3 light = center_light * center_weight;

#if COLORED_LIGHTS_SHADOWS > 0
    // Light only grows towards a source, so the steps from each voxel to its
    // brightest neighbor add up to the vector to the source. The neighbor has
    // to be brighter than this voxel: two voxels that took each other's
    // offset would keep an old one for good
    float brightest = max_of(center_light);
    float brightest_source = 0.0;
    ivec3 brightest_offset = ivec3(0);
#endif

    for (int i = 0; i < 6; ++i) {
        vec4 neighbor = texelFetch(
            light_sampler,
            clamp_to_voxel_volume(pos + face_offsets[i]),
            0
        );
        vec3 neighbor_light = neighbor.rgb;

#if COLORED_LIGHTS_SHADOWS > 0
        float neighbor_level = max_of(neighbor_light);

        // Unlit voxels, which is most of the volume, and solid blocks hold no
        // offset
        if (brightest > 0.0 && neighbor_level > brightest) {
            brightest = neighbor_level;
            brightest_source = neighbor.a;
            brightest_offset = face_offsets[i];
        }
#endif

#if COLORED_LIGHTS_BOUNCE > 0
        // A neighbor without any light is a solid block, which hands back
        // part of what reaches it. Unlit air ahead of the light does the same
        // for the few frames until it is reached
        if (max_of(neighbor_light) <= 0.0) {
            neighbor_light = center_light * (0.01 * float(COLORED_LIGHTS_BOUNCE));
        }
#endif

        light += neighbor_light;
    }

#if COLORED_LIGHTS_SHADOWS > 0
    light_source = step_light_source(brightest_source, brightest_offset);
#endif

    return light * rcp(7.0 * center_weight);
}

void update_lpv(writeonly image3D light_img, sampler3D light_sampler) {
    vec3 current_center
        = get_voxel_volume_center(gbufferModelViewInverse[2].xyz);
    vec3 previous_center = get_voxel_volume_center(vec3(
        gbufferPreviousModelView[0].z,
        gbufferPreviousModelView[1].z,
        gbufferPreviousModelView[2].z
    ));

    ivec3 pos = ivec3(gl_GlobalInvocationID);
    ivec3 previous_pos = ivec3(
        vec3(pos) - floor(previousCameraPosition) + floor(cameraPosition)
        - current_center + previous_center
    );

    uint block_id = texelFetch(voxel_sampler, pos, 0).x;
    bool transparent = block_id == 0u || block_id >= 128u;
    block_id = block_id & 127;
    float light_source;
    vec3 light_avg = gather_light(light_sampler, previous_pos, light_source);
    vec3 emitted_light = sqr(get_emitted_light(block_id));
    vec3 tint = sqr(get_tint(block_id, transparent));

    vec3 light = emitted_light + light_avg * tint;

#if COLORED_LIGHTS_SHADOWS > 0
    if (is_emitter(block_id)) {
        light_source = pack_light_source(ivec3(0));
    }
#endif

    imageStore(light_img, pos, vec4(light, light_source));
}

#endif // INCLUDE_LIGHTING_LPV_FLOODFILL
