#!/usr/bin/env python3
"""
scripts/style_lab.py — Deterministic PBR & GLB Style Transformer for Coal Street.
Mathematically transforms existing textures, extracted sidecar maps, and embedded
binary .glb textures from a pristine .raw_backup/ cache so you can tweak numbers
and re-run freely without generational quality loss.

Commands:
  python scripts/style_lab.py --list
  python scripts/style_lab.py --preset A_bleach_grit
  python scripts/style_lab.py --preset B_sculpted_planes
  python scripts/style_lab.py --preset C_inked_cavity
  python scripts/style_lab.py --preset D_ps2_crunch
  python scripts/style_lab.py --preset CUSTOM
  python scripts/style_lab.py --restore
"""
import argparse
import io
import json
import shutil
import struct
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

# =====================================================================
# 1. GRANULAR STYLE KNOBS (EDIT "CUSTOM" TO BE THE FINAL JUDGE)
# =====================================================================
PRESETS = {
    "0_raw": {
        "despeckle_passes": 0,
        "saturation": 1.00,
        "kill_greens": 0.00,
        "palette_pull": 0.00,
        "shadow_rgb": (18, 24, 34),
        "highlight_rgb": (232, 214, 184),
        "tonal_steps": 0,
        "bayer_dither": 0.00,
        "cavity_ink": 0.00,
        "ridge_wear": 0.00,
        "roughness_floor": 0.00,
        "roughness_gain": 1.00,
        "normal_micro_tame": 0.00,
        "normal_macro_boost": 1.00,
        "texel_scale": 1.00,
    },
    "A_bleach_grit": {
        "despeckle_passes": 1,
        "saturation": 0.62,
        "kill_greens": 0.60,
        "palette_pull": 0.26,
        "shadow_rgb": (15, 21, 31),
        "highlight_rgb": (222, 208, 184),
        "tonal_steps": 0,
        "bayer_dither": 0.00,
        "cavity_ink": 0.36,
        "ridge_wear": 0.14,
        "roughness_floor": 0.46,
        "roughness_gain": 1.08,
        "normal_micro_tame": 0.35,
        "normal_macro_boost": 1.15,
        "texel_scale": 1.00,
    },
    "B_sculpted_planes": {
        "despeckle_passes": 3,
        "saturation": 0.80,
        "kill_greens": 0.50,
        "palette_pull": 0.32,
        "shadow_rgb": (19, 25, 39),
        "highlight_rgb": (238, 212, 172),
        "tonal_steps": 22,
        "bayer_dither": 0.12,
        "cavity_ink": 0.52,
        "ridge_wear": 0.22,
        "roughness_floor": 0.58,
        "roughness_gain": 1.15,
        "normal_micro_tame": 0.60,
        "normal_macro_boost": 1.25,
        "texel_scale": 1.00,
    },
    "C_inked_cavity": {
        "despeckle_passes": 2,
        "saturation": 0.74,
        "kill_greens": 0.55,
        "palette_pull": 0.30,
        "shadow_rgb": (13, 15, 23),
        "highlight_rgb": (235, 205, 165),
        "tonal_steps": 14,
        "bayer_dither": 0.00,
        "cavity_ink": 0.85,
        "ridge_wear": 0.28,
        "roughness_floor": 0.64,
        "roughness_gain": 1.20,
        "normal_micro_tame": 0.50,
        "normal_macro_boost": 1.30,
        "texel_scale": 1.00,
    },
    "D_ps2_crunch": {
        "despeckle_passes": 1,
        "saturation": 0.78,
        "kill_greens": 0.45,
        "palette_pull": 0.30,
        "shadow_rgb": (22, 24, 38),
        "highlight_rgb": (228, 206, 170),
        "tonal_steps": 12,
        "bayer_dither": 0.45,
        "cavity_ink": 0.48,
        "ridge_wear": 0.18,
        "roughness_floor": 0.52,
        "roughness_gain": 1.10,
        "normal_micro_tame": 0.45,
        "normal_macro_boost": 1.10,
        "texel_scale": 0.50,
    },
}

# Tweak your own exact numbers right here:
PRESETS["CUSTOM"] = {
    "despeckle_passes": 2,
    "saturation": 0.76,
    "kill_greens": 0.55,
    "palette_pull": 0.30,
    "shadow_rgb": (16, 22, 34),
    "highlight_rgb": (234, 210, 174),
    "tonal_steps": 20,
    "bayer_dither": 0.10,
    "cavity_ink": 0.55,
    "ridge_wear": 0.20,
    "roughness_floor": 0.56,
    "roughness_gain": 1.12,
    "normal_micro_tame": 0.50,
    "normal_macro_boost": 1.22,
    "texel_scale": 1.00,
}

BAYER_4X4 = (
    np.array(
        [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]],
        dtype=np.float32,
    )
    / 16.0
    - 0.5
)

IMAGE_EXTS = {".png", ".jpg", ".jpeg"}


# =====================================================================
# 2. DETERMINISTIC PIXEL & NORMAL-VECTOR OPERATORS
# =====================================================================
def edge_preserving_smooth(rgb: np.ndarray, passes: int) -> np.ndarray:
    if passes <= 0:
        return rgb
    try:
        import cv2
        out = (np.clip(rgb, 0.0, 1.0) * 255.0).astype(np.uint8)
        for _ in range(passes):
            out = cv2.bilateralFilter(out, d=7, sigmaColor=38, sigmaSpace=7)
        return out.astype(np.float32) / 255.0
    except ImportError:
        cur = rgb.copy()
        for _ in range(passes):
            pil = Image.fromarray((np.clip(cur, 0.0, 1.0) * 255.0).astype(np.uint8))
            blur = np.asarray(pil.filter(ImageFilter.GaussianBlur(radius=2.0)), dtype=np.float32) / 255.0
            diff = np.linalg.norm(cur - blur, axis=-1, keepdims=True)
            weight = np.exp(-((diff / 0.11) ** 2))
            cur = cur * (1.0 - weight) + blur * weight
        return cur


def curvature_from_normal(normal_img: Image.Image, target_size: tuple[int, int]) -> tuple[np.ndarray, np.ndarray]:
    n_resized = normal_img.convert("RGB").resize(target_size, Image.Resampling.BILINEAR)
    n = np.asarray(n_resized, dtype=np.float32) / 255.0 * 2.0 - 1.0
    dnx_dx = np.gradient(n[:, :, 0], axis=1)
    dny_dy = np.gradient(-n[:, :, 1], axis=0)
    div = dnx_dx + dny_dy
    return np.clip(-div * 2.2, 0.0, 1.0), np.clip(div * 2.2, 0.0, 1.0)


def process_normal_map(img: Image.Image, cfg: dict) -> Image.Image:
    rgb = np.asarray(img.convert("RGB"), dtype=np.float32) / 255.0
    n = rgb * 2.0 - 1.0
    tame = float(cfg["normal_micro_tame"])
    boost = float(cfg["normal_macro_boost"])
    if tame > 0.0 or boost != 1.0:
        pil_xy = Image.fromarray((np.clip(rgb, 0.0, 1.0) * 255.0).astype(np.uint8))
        macro_rgb = np.asarray(pil_xy.filter(ImageFilter.GaussianBlur(radius=1.8)), dtype=np.float32) / 255.0
        macro_n = macro_rgb * 2.0 - 1.0
        micro_n = n - macro_n
        n[:, :, 0:2] = macro_n[:, :, 0:2] * boost + micro_n[:, :, 0:2] * (1.0 - tame)
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
    res = Image.fromarray(np.clip((n * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8), mode="RGB")
    if cfg["texel_scale"] < 1.0:
        w, h = res.size
        sw, sh = max(16, int(w * cfg["texel_scale"])), max(16, int(h * cfg["texel_scale"]))
        res = res.resize((sw, sh), Image.Resampling.BILINEAR).resize((w, h), Image.Resampling.NEAREST)
    return res


def process_albedo_map(img: Image.Image, cfg: dict, normal_img: Image.Image | None = None) -> Image.Image:
    has_alpha = img.mode in ("RGBA", "LA")
    rgba = np.asarray(img.convert("RGBA"), dtype=np.float32) / 255.0
    rgb, alpha = rgba[:, :, :3], rgba[:, :, 3:4]

    rgb = edge_preserving_smooth(rgb, int(cfg["despeckle_passes"]))

    if cfg["kill_greens"] > 0.0:
        green_excess = np.maximum(0.0, rgb[:, :, 1] - np.maximum(rgb[:, :, 0], rgb[:, :, 2]))
        rgb[:, :, 1] -= green_excess * float(cfg["kill_greens"])
        rgb[:, :, 2] += green_excess * float(cfg["kill_greens"]) * 0.25

    luma = 0.2126 * rgb[:, :, 0:1] + 0.7152 * rgb[:, :, 1:2] + 0.0722 * rgb[:, :, 2:3]
    rgb = luma + (rgb - luma) * float(cfg["saturation"])

    if cfg["palette_pull"] > 0.0:
        sh = np.array(cfg["shadow_rgb"], dtype=np.float32).reshape((1, 1, 3)) / 255.0
        hi = np.array(cfg["highlight_rgb"], dtype=np.float32).reshape((1, 1, 3)) / 255.0
        grade = sh * (1.0 - luma) + hi * luma
        rgb = rgb * (1.0 - float(cfg["palette_pull"])) + grade * float(cfg["palette_pull"])

    if cfg["cavity_ink"] > 0.0 or cfg["ridge_wear"] > 0.0:
        if normal_img is not None:
            cavity, ridge = curvature_from_normal(normal_img, img.size)
        else:
            pil_l = Image.fromarray((np.clip(luma[:, :, 0], 0.0, 1.0) * 255.0).astype(np.uint8))
            local_mean = np.asarray(pil_l.filter(ImageFilter.GaussianBlur(radius=3.0)), dtype=np.float32) / 255.0
            delta = luma[:, :, 0] - local_mean
            cavity = np.clip(-delta * 3.0, 0.0, 1.0)
            ridge = np.clip(delta * 2.5, 0.0, 1.0)
        rgb *= 1.0 - cavity[:, :, None] * float(cfg["cavity_ink"]) * 0.72
        rgb += ridge[:, :, None] * float(cfg["ridge_wear"]) * 0.14

    steps = int(cfg["tonal_steps"])
    if steps >= 2:
        h, w = rgb.shape[:2]
        if cfg["bayer_dither"] > 0.0:
            tiled = np.tile(BAYER_4X4, (h // 4 + 1, w // 4 + 1))[:h, :w, None]
            rgb = rgb + tiled * (float(cfg["bayer_dither"]) / steps)
        l_now = np.maximum(0.2126 * rgb[:, :, 0:1] + 0.7152 * rgb[:, :, 1:2] + 0.0722 * rgb[:, :, 2:3], 1e-5)
        l_quant = np.round(l_now * steps) / steps
        rgb = rgb * (l_quant / l_now)

    out_rgba = np.concatenate([np.clip(rgb, 0.0, 1.0), alpha], axis=-1)
    res = Image.fromarray((out_rgba * 255.0).astype(np.uint8), mode="RGBA")
    if not has_alpha:
        res = res.convert("RGB")

    if cfg["texel_scale"] < 1.0:
        w, h = res.size
        sw, sh = max(16, int(w * cfg["texel_scale"])), max(16, int(h * cfg["texel_scale"]))
        res = res.resize((sw, sh), Image.Resampling.BOX).resize((w, h), Image.Resampling.NEAREST)
    return res


def process_orm_or_roughness(img: Image.Image, cfg: dict, is_packed_arm: bool) -> Image.Image:
    arr = np.asarray(img.convert("RGB"), dtype=np.float32) / 255.0
    floor = float(cfg["roughness_floor"])
    gain = float(cfg["roughness_gain"])
    if is_packed_arm:
        metal = arr[:, :, 2]
        rough = np.clip(arr[:, :, 1] * gain, 0.04, 1.0)
        dielectric = np.maximum(rough, floor + (1.0 - floor) * rough * 0.35)
        arr[:, :, 1] = dielectric * (1.0 - metal) + rough * metal
    else:
        rough = np.clip(arr * gain, 0.04, 1.0)
        arr = np.maximum(rough, floor + (1.0 - floor) * rough * 0.35)
    out = Image.fromarray(np.clip(arr * 255.0, 0, 255).astype(np.uint8), mode="RGB")
    return out if img.mode == "RGB" else out.convert(img.mode)


# =====================================================================
# 3. BINARY .GLB + SIDECAR TEXTURE DISCOVERY & NON-DESTRUCTIVE BACKUP
# =====================================================================
def inspect_glb_image_roles(glb_path: Path) -> dict[int, str]:
    data = glb_path.read_bytes()
    if len(data) < 20:
        return {}
    magic, version, _ = struct.unpack_from("<III", data, 0)
    if magic != 0x46546C67 or version != 2:
        return {}
    chunk_len, chunk_type = struct.unpack_from("<II", data, 12)
    if chunk_type != 0x4E4F534A:
        return {}
    g = json.loads(data[20 : 20 + chunk_len].decode("utf-8"))
    textures = g.get("textures", [])
    roles: dict[int, str] = {}

    def src(tex_info):
        if isinstance(tex_info, dict) and tex_info.get("index") is not None:
            t_i = tex_info["index"]
            if 0 <= t_i < len(textures):
                return textures[t_i].get("source")
        return None

    for mat in g.get("materials", []):
        pbr = mat.get("pbrMetallicRoughness", {})
        if (i := src(pbr.get("baseColorTexture"))) is not None:
            roles[i] = "albedo"
        if (i := src(pbr.get("metallicRoughnessTexture"))) is not None:
            roles[i] = "arm"
        if (i := src(mat.get("normalTexture"))) is not None:
            roles[i] = "normal"
    return roles


def classify_texture_file(path: Path, backup_root: Path, assets_root: Path) -> str:
    stem = path.stem.lower()
    if "_" in path.stem:
        prefix, tail = path.stem.rsplit("_", 1)
        if tail.isdigit():
            rel_dir = path.parent.relative_to(backup_root)
            candidate_glb = backup_root / rel_dir / f"{prefix}.glb"
            if not candidate_glb.exists():
                candidate_glb = assets_root / rel_dir / f"{prefix}.glb"
            if candidate_glb.exists():
                return inspect_glb_image_roles(candidate_glb).get(int(tail), "other")

    checks = [
        ("skip", ("normaldx", "nor_dx", "disp", "displacement", "height", "preview", "emission", "emit")),
        ("normal", ("normalgl", "nor_gl", "normal", "_nor")),
        ("arm", ("_arm", "_orm", "roughnessmetallic", "metallicroughness")),
        ("roughness", ("roughness", "_rough", "rough")),
        ("albedo", ("albedo", "basecolor", "color", "diffuse", "_diff", "_col")),
    ]
    best_pos, best_kind = -1, "albedo" if "characters" in path.parts else "other"
    if best_kind == "albedo" and looks_like_normal(path):
        best_kind = "normal"
    for kind, words in checks:
        for w in words:
            pos = stem.rfind(w)
            if pos > best_pos:
                best_pos, best_kind = pos, kind
    return best_kind


def looks_like_normal(path: Path) -> bool:
    """A tangent-space normal map says so itself: flat violet on average, whatever the file is called."""
    small = np.asarray(Image.open(path).convert("RGB").resize((64, 64)), dtype=np.float32).reshape(-1, 3).mean(axis=0)
    return bool(small[2] > 200.0 and abs(small[0] - 128.0) < 20.0 and abs(small[1] - 128.0) < 20.0)


ROLE_WORDS = ("normalgl", "nor_gl", "normal", "nor", "albedo", "basecolor", "color", "diffuse", "diff", "col")


def texture_family(path: Path) -> str:
    """`barrel_03_nor_gl_1k` and `barrel_03_diff_1k` are both `barrel_03_*_1k`."""
    stem = path.stem.lower()
    for word in ROLE_WORDS:
        pos = stem.rfind(word)
        if pos >= 0:
            return stem[:pos] + "*" + stem[pos + len(word) :]
    return stem


def glb_partner(path: Path) -> Path | None:
    """The normal map that shares a material with this one, for pictures Godot has lifted out of a .glb (`sedan_0.png`)."""
    prefix, _, tail = path.stem.rpartition("_")
    glb = path.with_name(f"{prefix}.glb")
    if not tail.isdigit() or not glb.exists():
        return None
    data = glb.read_bytes()
    chunk_len = struct.unpack_from("<I", data, 12)[0]
    g = json.loads(data[20 : 20 + chunk_len].decode("utf-8"))
    textures = g.get("textures", [])
    for mat in g.get("materials", []):
        color = mat.get("pbrMetallicRoughness", {}).get("baseColorTexture")
        bumps = mat.get("normalTexture")
        if color and bumps and textures[color["index"]].get("source") == int(tail):
            found = sorted(path.parent.glob(f"{prefix}_{textures[bumps['index']].get('source')}.*"))
            return next((f for f in found if f.suffix.lower() in IMAGE_EXTS), None)
    return None


def normal_partner(path: Path, normals: list[Path]) -> Path | None:
    """The normal map that belongs to this albedo, and never a neighbour's: a folder of props has dozens."""
    if (found := glb_partner(path)) is not None:
        return found
    same = [n for n in normals if texture_family(n) == texture_family(path)]
    if same:
        return same[0]
    # Lifted out of an .fbx, which nobody here can look inside: `luther_gaines_0` and `luther_gaines_3` are at least the same man.
    prefix, _, tail = path.stem.rpartition("_")
    kin = [n for n in normals if tail.isdigit() and n.stem.rpartition("_")[0] == prefix]
    if len(kin) == 1:
        return kin[0]
    # A folder with one surface in it has one normal map, and no doubt about whose it is.
    return normals[0] if len(normals) == 1 and "textures" in path.parts and "props" not in path.parts else None


def transform_glb_bytes(glb_bytes: bytes, cfg: dict) -> bytes:
    magic, version, _ = struct.unpack_from("<III", glb_bytes, 0)
    if magic != 0x46546C67 or version != 2:
        return glb_bytes
    offset, json_dict, bin_blob = 12, None, bytearray()
    while offset < len(glb_bytes):
        c_len, c_type = struct.unpack_from("<II", glb_bytes, offset)
        offset += 8
        c_data = glb_bytes[offset : offset + c_len]
        offset += c_len
        if c_type == 0x4E4F534A:
            json_dict = json.loads(c_data.decode("utf-8"))
        elif c_type == 0x004E4942:
            bin_blob = bytearray(c_data)

    if not json_dict or not json_dict.get("images"):
        return glb_bytes

    textures = json_dict.get("textures", [])
    images = json_dict.get("images", [])
    bvs = json_dict.get("bufferViews", [])

    def src(t_info):
        if isinstance(t_info, dict) and t_info.get("index") is not None:
            ti = t_info["index"]
            return textures[ti].get("source") if 0 <= ti < len(textures) else None
        return None

    albedo_set, normal_set, arm_set, paired_norm = set(), set(), set(), {}
    for mat in json_dict.get("materials", []):
        pbr = mat.get("pbrMetallicRoughness", {})
        a_i = src(pbr.get("baseColorTexture"))
        m_i = src(pbr.get("metallicRoughnessTexture"))
        n_i = src(mat.get("normalTexture"))
        if a_i is not None:
            albedo_set.add(a_i)
            if n_i is not None:
                paired_norm[a_i] = n_i
        if m_i is not None:
            arm_set.add(m_i)
        if n_i is not None:
            normal_set.add(n_i)

    def read_pil(idx: int):
        bv_i = images[idx].get("bufferView")
        if bv_i is None:
            return None
        bv = bvs[bv_i]
        bo, bl = int(bv.get("byteOffset", 0)), int(bv["byteLength"])
        return Image.open(io.BytesIO(bytes(bin_blob[bo : bo + bl])))

    raw_norms = {i: read_pil(i) for i in normal_set}
    for idx, im_def in enumerate(images):
        if im_def.get("bufferView") is None:
            continue
        pil = read_pil(idx)
        if pil is None:
            continue
        if idx in normal_set:
            out = process_normal_map(pil, cfg)
        elif idx in arm_set:
            out = process_orm_or_roughness(pil, cfg, is_packed_arm=True)
        elif idx in albedo_set:
            out = process_albedo_map(pil, cfg, raw_norms.get(paired_norm.get(idx)))
        else:
            continue

        buf = io.BytesIO()
        if im_def.get("mimeType") == "image/jpeg" and out.mode == "RGB":
            out.save(buf, format="JPEG", quality=92)
        else:
            out.save(buf, format="PNG")
            im_def["mimeType"] = "image/png"
        enc = buf.getvalue()
        if len(bin_blob) % 4:
            bin_blob.extend(b"\x00" * (4 - len(bin_blob) % 4))
        bvs.append({"buffer": 0, "byteOffset": len(bin_blob), "byteLength": len(enc)})
        bin_blob.extend(enc)
        im_def["bufferView"] = len(bvs) - 1

    if len(bin_blob) % 4:
        bin_blob.extend(b"\x00" * (4 - len(bin_blob) % 4))
    json_dict["buffers"][0]["byteLength"] = len(bin_blob)
    jb = json.dumps(json_dict, separators=(",", ":")).encode("utf-8")
    if len(jb) % 4:
        jb += b" " * (4 - len(jb) % 4)
    total = 12 + 8 + len(jb) + 8 + len(bin_blob)
    return (
        struct.pack("<III", 0x46546C67, 2, total)
        + struct.pack("<II", len(jb), 0x4E4F534A)
        + jb
        + struct.pack("<II", len(bin_blob), 0x004E4942)
        + bytes(bin_blob)
    )


def ensure_backup(assets_root: Path, backup_root: Path) -> int:
    copied = 0
    for p in assets_root.rglob("*"):
        if not p.is_file() or ".raw_backup" in p.parts or p.suffix.lower() not in (IMAGE_EXTS | {".glb"}):
            continue
        dst = backup_root / p.relative_to(assets_root)
        if not dst.exists():
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(p, dst)
            copied += 1
    return copied


def restore_backup(assets_root: Path) -> None:
    backup_root = assets_root / ".raw_backup"
    if not backup_root.exists():
        print("No .raw_backup/ folder found yet; assets are still untouched.")
        return
    restored = 0
    for src in backup_root.rglob("*"):
        if src.is_file():
            dst = assets_root / src.relative_to(backup_root)
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dst)
            restored += 1
    print(f"Restored {restored} original stock files from .raw_backup/.")


def apply_preset(assets_root: Path, preset_name: str) -> None:
    cfg = PRESETS[preset_name]
    backup_root = assets_root / ".raw_backup"
    newly_backed = ensure_backup(assets_root, backup_root)
    if newly_backed:
        print(f"Backed up {newly_backed} untouched source files into {backup_root}")

    if preset_name == "0_raw":
        restore_backup(assets_root)
        return

    tex_count, glb_count = 0, 0
    by_dir: dict[Path, list[Path]] = {}
    for p in backup_root.rglob("*"):
        if p.is_file():
            by_dir.setdefault(p.parent, []).append(p)

    for _, files in by_dir.items():
        normals = [f for f in files if f.suffix.lower() in IMAGE_EXTS and classify_texture_file(f, backup_root, assets_root) == "normal"]

        for src_file in files:
            dst_file = assets_root / src_file.relative_to(backup_root)
            ext = src_file.suffix.lower()
            if ext == ".glb":
                dst_file.write_bytes(transform_glb_bytes(src_file.read_bytes(), cfg))
                glb_count += 1
            elif ext in IMAGE_EXTS:
                role = classify_texture_file(src_file, backup_root, assets_root)
                if role in ("skip", "other"):
                    shutil.copy2(src_file, dst_file)
                    continue
                img = Image.open(src_file)
                if role == "normal":
                    out = process_normal_map(img, cfg)
                elif role in ("arm", "roughness"):
                    out = process_orm_or_roughness(img, cfg, is_packed_arm=(role == "arm"))
                else:
                    partner = normal_partner(src_file, normals)
                    out = process_albedo_map(img, cfg, Image.open(partner) if partner is not None else None)
                if ext in (".jpg", ".jpeg"):
                    out.convert("RGB").save(dst_file, format="JPEG", quality=92)
                else:
                    out.save(dst_file, format="PNG")
                tex_count += 1

    print(f"Applied '{preset_name}': transformed {tex_count} textures and {glb_count} binary .glb models.")


def main() -> None:
    ap = argparse.ArgumentParser(description="Deterministic PBR & GLB Style Transformer")
    ap.add_argument("--assets", default="godot_project/assets", help="Path to godot_project/assets")
    ap.add_argument("--preset", choices=list(PRESETS.keys()), help="Style recipe to apply")
    ap.add_argument("--restore", action="store_true", help="Restore untouched originals from .raw_backup/")
    ap.add_argument("--list", action="store_true", help="List presets and knob values")
    args = ap.parse_args()

    assets_root = Path(args.assets)
    if args.list:
        for k, v in PRESETS.items():
            print(f"\n[{k}]")
            for param, val in v.items():
                print(f"  {param:20s} = {val}")
        return
    if args.restore:
        restore_backup(assets_root)
        return
    if args.preset:
        apply_preset(assets_root, args.preset)
        return
    ap.print_help()


if __name__ == "__main__":
    main()