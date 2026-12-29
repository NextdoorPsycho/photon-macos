#if !defined INCLUDE_LIGHTING_LPV_LIGHT_SOURCE
#define INCLUDE_LIGHTING_LPV_LIGHT_SOURCE

// Offset in blocks from a voxel to the light source that lights it most, for
// the shadow rays in get_lpv_light_visibility(). The compute path keeps it in
// the alpha channel of the light volume, a half float. Its 11 bits of
// precision cannot hold three integers, but its bit pattern can: the offset
// is counted through the 61440 patterns of normal half floats, and 0 stands
// for no known source

const int max_light_source_offset = 19;
const int light_source_radix = 2 * max_light_source_offset + 1;

float pack_light_source(ivec3 offset) {
    ivec3 digits = offset + max_light_source_offset;
    uint index = uint(
        digits.x + light_source_radix * (digits.y + light_source_radix * digits.z)
    );

    // The first 30720 patterns are positive, the rest negative
    bool negative = index >= 30720u;
    uint magnitude = (negative ? index - 30720u : index) + 1024u;

    // The same number as a 32 bit float: exponent bias 127 instead of 15, 13
    // more bits of mantissa
    return uintBitsToFloat(
        (magnitude + (112u << 10)) << 13 | (negative ? 1u << 31 : 0u)
    );
}

ivec3 unpack_light_source(float packed_offset) {
    uint bits = floatBitsToUint(packed_offset);
    uint magnitude = ((bits & 0x7fffffffu) >> 13) - (112u << 10);
    int index = int(magnitude) - 1024 + ((bits >> 31) != 0u ? 30720 : 0);

    return ivec3(
               index % light_source_radix,
               (index / light_source_radix) % light_source_radix,
               index / (light_source_radix * light_source_radix)
           )
        - max_light_source_offset;
}

// Offset of a voxel whose neighbor at `neighbor_offset` holds `packed_offset`
float step_light_source(float packed_offset, ivec3 neighbor_offset) {
    if (packed_offset == 0.0) {
        return 0.0;
    }

    ivec3 offset = unpack_light_source(packed_offset) + neighbor_offset;

    // While lights change the offsets are stale and can run in circles
    if (any(greaterThan(abs(offset), ivec3(max_light_source_offset)))) {
        return 0.0;
    }

    return pack_light_source(offset);
}

#endif // INCLUDE_LIGHTING_LPV_LIGHT_SOURCE
