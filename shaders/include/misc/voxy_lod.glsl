#if !defined INCLUDE_MISC_VOXY_LOD
#define INCLUDE_MISC_VOXY_LOD

// Voxy passes lightmap texture coordinates. Near terrain stores light levels
// from 0 to 1
vec2 get_voxy_light_levels(vec2 lightmap_uv) {
    return clamp01((lightmap_uv - 0.5 / 16.0) * (16.0 / 15.0));
}

// Blocks without an ID in block.properties have material 0, as near terrain
uint get_voxy_material_mask(uint custom_id) {
    return custom_id >= 10000u && custom_id < 10256u ? custom_id - 10000u : 0u;
}

#endif // INCLUDE_MISC_VOXY_LOD
