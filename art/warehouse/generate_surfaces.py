"""Original, tileable 256-pixel industrial surfaces and localized wear decals."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).parent
N = 256
rng = np.random.default_rng(94173)
Y, X = np.mgrid[0:N, 0:N] / N


def noise(rows, cols):
    grid = rng.random((rows, cols))
    yy, xx = Y * rows, X * cols
    i, j = np.floor(yy).astype(int), np.floor(xx).astype(int)
    fy, fx = yy - i, xx - j
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    return (
        grid[i % rows, j % cols] * (1 - fx) * (1 - fy)
        + grid[i % rows, (j + 1) % cols] * fx * (1 - fy)
        + grid[(i + 1) % rows, j % cols] * (1 - fx) * fy
        + grid[(i + 1) % rows, (j + 1) % cols] * fx * fy
    )


def toned(base, shade):
    return np.clip(np.asarray(base)[None, None, :] + shade[..., None], 0, 1)


def blend(a, b, mask):
    mask = np.clip(mask, 0, 1)[..., None]
    return a * (1 - mask) + b * mask


def u8(data):
    return np.clip(data * 255, 0, 255).astype(np.uint8)


def save_surface(name, color, height, roughness):
    # The palette is stepped at pixel scale; real shadows provide the large tonal changes.
    color = np.round(color * 96) / 96
    Image.fromarray(u8(color), "RGB").save(OUT / f"{name}.png")
    dx = -(np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 8
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 8
    normal = np.stack((dx, dy, np.ones_like(dx)), axis=-1)
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
    Image.fromarray(u8(normal * 0.5 + 0.5), "RGB").save(OUT / f"{name}_normal.png")
    Image.fromarray(u8(np.broadcast_to(roughness, (N, N))), "L").save(OUT / f"{name}_rough.png")


def scratch_mask(count, horizontal=False):
    image = Image.new("L", (N, N), 0)
    brush = ImageDraw.Draw(image)
    for _ in range(count):
        x, y = (int(n) for n in rng.integers(0, N, 2))
        angle = rng.uniform(-0.16, 0.16) if horizontal else rng.uniform(-1.0, 1.0)
        length = int(rng.integers(3, 22))
        dx, dy = int(np.cos(angle) * length), int(np.sin(angle) * length)
        value = int(rng.integers(36, 125))
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                brush.line((x + ox, y + oy, x + dx + ox, y + dy + oy), fill=value, width=1)
    return np.asarray(image, dtype=float) / 255


def tile_joint(value, width):
    return np.clip((width - np.minimum(value, 1 - value)) / width, 0, 1)


def chips(count):
    # Small, sharply shaped losses in paint concentrated along sheet edges.
    image = Image.new("L", (N, N), 0)
    brush = ImageDraw.Draw(image)
    for _ in range(count):
        x = int(rng.integers(5, N - 5))
        y = int(rng.choice([rng.integers(3, 16), rng.integers(N - 16, N - 3)]))
        rx, ry = int(rng.integers(1, 6)), int(rng.integers(1, 4))
        brush.polygon([(x-rx, y), (x, y-ry), (x+rx, y-1),
                       (x+rx-1, y+ry), (x-1, y+ry-1)], fill=int(rng.integers(120, 235)))
    return np.asarray(image, dtype=float) / 255


fine = rng.random((N, N)) - 0.5
micro = noise(89, 91) - 0.5
grain = noise(37, 41) - 0.5
cloud = noise(5, 6) - 0.5
aggregate = np.clip((noise(116, 107) - .76) * 3.0, 0, .6)
pinholes = (rng.random((N, N)) > .982).astype(float)
subtle = cloud * .022 + grain * .028 + micro * .027 + fine * .024

# Dry mineral texture. Casting seams, water marks, rust runoff and base dust are separate scene details.
concrete = toned((.64, .64, .615), subtle - .07 * aggregate - .065 * pinholes)
save_surface("concrete_weathered", concrete, .034 * grain + .028 * micro - .017 * pinholes,
             .88 + .055 * aggregate)

joint = np.maximum(tile_joint(X, .010), tile_joint(Y, .010))
joint_rim = np.clip(np.maximum(tile_joint(X, .021), tile_joint(Y, .021)) - joint, 0, 1)
floor_scuff = scratch_mask(115)
floor = toned((.52, .525, .515), subtle * 1.30 - .19 * joint + .052 * joint_rim
              + .095 * floor_scuff - .04 * aggregate)
save_surface("floor_worn", floor, .043 * grain - .047 * joint + .014 * joint_rim,
             .77 + .10 * joint - .14 * floor_scuff)

chip = chips(36)
scuff = scratch_mask(94)
brushing = (noise(71, 6) - .5) * .037 + fine * .012
paint = toned((.65, .665, .65), subtle * .45 + brushing + .10 * scuff)
exposed = toned((.40, .33, .26), fine * .05 + grain * .035)
paint = blend(paint, exposed, chip)
save_surface("enamel_chipped", paint, .022 * micro - chip * .033 - .015 * scuff,
             .57 + .27 * chip - .12 * scuff)

# Brushed steel stays distinct from oxidised fittings.
metal_scratches = scratch_mask(138, True)
brushed_metal = toned((.54, .555, .56), brushing * 1.45 + subtle * .40 + .19 * metal_scratches)
save_surface("steel_brushed", brushed_metal, .028 * brushing - .022 * metal_scratches,
             .45 + .07 * grain - .15 * metal_scratches)

rust_field = noise(8, 7) * .55 + noise(35, 43) * .32 + noise(92, 80) * .13
rust_mask = np.clip((rust_field - .63) * 6.4, 0, .91)
edge_rust = chips(45)
rust_mask = np.maximum(rust_mask, edge_rust * .8)
dark_metal = toned((.41, .415, .40), brushing + subtle * .7 + metal_scratches * .08)
orange_rust = toned((.56, .29, .14), grain * .11 + micro * .10 + fine*.055)
save_surface("rusted_iron", blend(dark_metal, orange_rust, rust_mask),
             .055 * rust_mask + .05 * micro, .49 + .43 * rust_mask)

planks = tile_joint((Y * 4) % 1, .038)
wood_grain = (
    (noise(110, 5)-.5) * .12 + (noise(152, 19)-.5) * .07
    + (noise(27, 4)-.5) * .065 + fine * .028
)
wood_scuff = scratch_mask(55, True)
wood = toned((.58, .445, .30), wood_grain + cloud * .045 - planks*.19 + .12*wood_scuff)
save_surface("timber_used", wood, wood_grain*.22 - planks*.040,
             .73 + .17*planks - .10 * wood_scuff)

tread = np.clip(1 - np.minimum((X * 14) % 1, 1 - (X*14) % 1)*9, 0, 1)
rubber = toned((.24, .25, .25), fine*.034 + micro*.017 + tread*.035)
save_surface("rubber_worn", rubber, tread*.026 + micro*.014, .94 + .025*grain)


def save_alpha(name, rgb, alpha):
    pixels = np.empty((N, N, 4), dtype=np.uint8)
    pixels[:, :, :3] = np.asarray(rgb, dtype=np.uint8)
    pixels[:, :, 3] = u8(alpha)
    Image.fromarray(pixels, "RGBA").save(OUT / f"{name}.png")


radius = np.sqrt(((X-.5)*2)**2+((Y-.5)*2)**2)
edge_fade = np.clip(1-radius, 0, 1)
contact = np.clip((1 - radius * radius) * 1.10, 0, 1) ** 1.8
save_alpha("contact_grime", (15, 17, 16), contact * (.77 + .13 * noise(9, 10)))

# Vertical leak trails taper away from their real origin at a pipe or joint.
water = np.zeros((N, N))
for position, top, length, spread in [(0.31, .055, .68, .075), (.45, .035, .86, .047), (.58, .10, .45, .095)]:
    along = np.clip((Y - top) / length, 0, 1)
    center = position + np.sin(Y * 11 + position * 28) * .012
    across = np.clip(1 - np.abs(X - center) / (spread * (1 - .70 * along)), 0, 1)
    vertical = (Y >= top) * (Y <= top + length) * (1 - along)**.55
    water = np.maximum(water, across * vertical)
water *= .55 + .45 * noise(22, 29)
save_alpha("wall_watermarks", (48, 52, 43), water * .70)
dust = np.clip((Y - .31) / .69, 0, 1)**1.65
dust *= .32 + .68 * noise(12, 53)
dust *= np.clip(np.minimum(X, 1-X) * 10, 0, 1)
save_alpha("wall_dust", (52, 53, 46), dust * .57)

spill_mask = np.clip((edge_fade + (noise(13, 15)-.5)*.19-.20)*1.35, 0, .8)
save_alpha("oil_spill", (31, 33, 30), spill_mask)
floor_wear = scratch_mask(180, True) * np.clip(1 - radius**1.5, 0, 1)
save_alpha("traffic_scuffs", (105, 104, 95), floor_wear * 0.90)
save_alpha("mist_soft", (174, 191, 188), edge_fade**1.9*(.38+.55*noise(7, 9)))

# One padded atlas allows all small static wear stamps within a room to share a mesh.
wear_tiles = [
    ("contact_grime", .92), ("oil_spill", .69), ("wall_watermarks", .83),
    ("wall_dust", .75), ("traffic_scuffs", .78),
]
atlas = Image.new("RGBA", (N * 4, N * 2), (0, 0, 0, 0))
for index, (name, opacity) in enumerate(wear_tiles):
    with Image.open(OUT / f"{name}.png") as image:
        tile = image.resize((248, 248), Image.Resampling.BILINEAR).convert("RGBA")
    alpha = tile.getchannel("A").point(lambda value: int(value * opacity))
    tile.putalpha(alpha)
    atlas.paste(tile, ((index % 4) * N + 4, (index // 4) * N + 4))
atlas.save(OUT / "wear_atlas.png")
