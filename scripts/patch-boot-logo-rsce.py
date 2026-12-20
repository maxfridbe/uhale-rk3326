#!/usr/bin/env python3
"""Convert an image into an exact 1920x1080 8-bit 255-color BMP (2,074,674 bytes)
and patch logo.bmp + logo_kernel.bmp inside both resource.img and boot.img RSCE tables
for Rockchip RK3326 Uhale (rk3326c) frames.

Usage:
    python3 patch-boot-logo-rsce.py <input_image> <resource_in.img> <boot_in.img> <resource_out.img> <boot_out.img>
"""
import io
import os
import struct
import sys
from PIL import Image

EXPECTED_BMP_SIZE = 2074674  # 14 + 40 + 255*4 + 1920*1080


def make_8bit_bmp(src_path: str) -> bytes:
    im = Image.open(src_path).convert("RGB")
    if im.size != (1920, 1080):
        im = im.resize((1920, 1080), Image.Resampling.LANCZOS)
    q = im.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    buf = io.BytesIO()
    q.save(buf, format="BMP")
    data = buf.getvalue()
    if len(data) != EXPECTED_BMP_SIZE:
        raise ValueError(f"Expected {EXPECTED_BMP_SIZE}-byte 8-bit BMP, got {len(data)} bytes")
    return data


def patch_rsce_image(in_path: str, out_path: str, bmp_bytes: bytes) -> None:
    buf = bytearray(open(in_path, "rb").read())
    pos = buf.find(b"RSCE")
    if pos < 0:
        raise ValueError(f"No RSCE magic found in {in_path}")

    _, _, _, tbl_off, entry_blks, entry_cnt = struct.unpack_from("<HHBBHI", buf, pos + 4)
    patched = 0
    for i in range(entry_cnt):
        e_off = pos + (tbl_off + i * entry_blks) * 512
        entry_name = buf[e_off + 4 : e_off + 260].split(b"\x00")[0].decode("ascii", "replace")
        blk_off, orig_size = struct.unpack_from("<II", buf, e_off + 260)
        if entry_name in ("logo.bmp", "logo_kernel.bmp"):
            data_off = pos + blk_off * 512
            if len(bmp_bytes) > orig_size:
                raise ValueError(
                    f"{in_path}:{entry_name} slot is {orig_size} B, smaller than {len(bmp_bytes)} B"
                )
            buf[data_off : data_off + len(bmp_bytes)] = bmp_bytes
            if len(bmp_bytes) < orig_size:
                buf[data_off + len(bmp_bytes) : data_off + orig_size] = b"\x00" * (
                    orig_size - len(bmp_bytes)
                )
            struct.pack_into("<I", buf, e_off + 264, len(bmp_bytes))
            patched += 1
            print(
                f"Patched {os.path.basename(in_path)}:{entry_name} @ 0x{data_off:x} "
                f"({orig_size} -> {len(bmp_bytes)} B)"
            )

    if patched != 2:
        raise ValueError(f"Expected 2 logo slots in {in_path}, patched {patched}")
    with open(out_path, "wb") as f:
        f.write(buf)


def main() -> None:
    if len(sys.argv) != 6:
        sys.exit(
            f"Usage: {sys.argv[0]} <input_image> <resource_in.img> <boot_in.img> "
            "<resource_out.img> <boot_out.img>"
        )
    src_img, res_in, boot_in, res_out, boot_out = sys.argv[1:]
    bmp_bytes = make_8bit_bmp(src_img)
    print(f"Encoded 1920x1080 8-bit 255-color BMP: {len(bmp_bytes)} bytes")
    patch_rsce_image(res_in, res_out, bmp_bytes)
    patch_rsce_image(boot_in, boot_out, bmp_bytes)
    print("All 4 RSCE boot logo slots patched cleanly.")


if __name__ == "__main__":
    main()
