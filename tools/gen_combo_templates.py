#!/usr/bin/env python3
"""Template sheets for the artist: one PNG per weapon in docs/combo_sheets/,
laid out like the boss sheets (one row per combo hit, numbered frames,
windup / strike / recovery brackets) with faint reference poses taken from
the current placeholder animations. Re-run after editing. Needs Pillow."""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "docs/combo_sheets")
os.makedirs(OUT, exist_ok=True)
FONT = os.path.join(ROOT, "assets/fonts/NotoSerif-Bold.ttf")
F_T = ImageFont.truetype(FONT, 26)
F_H = ImageFont.truetype(FONT, 17)
F_S = ImageFont.truetype(FONT, 13)
F_N = ImageFont.truetype(FONT, 12)

BG = (24, 16, 36)
BOX = (40, 28, 58)
GOLD = (236, 186, 104)
TEXT = (240, 230, 210)
DIM = (170, 160, 200)
PH = {"W": ((240, 200, 90), "Báo trước"), "S": ((255, 110, 110), "Ra đòn"), "R": ((190, 150, 255), "Thu đòn")}

# weapon: (Vietnamese name, [(hit title, what to draw, windup, strike, recovery)])
WEAPONS = {
    "sword_shield": ("Kiếm & Khiên", [
        ("Chém ngang", "Khiên giữ trước ngực, kiếm chém ngang từ trên xuống, vệt chém tím", 4, 4, 4),
        ("Đập khiên", "Bước tới, đẩy mạnh khiên ra trước, tia va chạm ở mặt khiên", 4, 4, 4),
        ("Chém hất lên (kết thúc)", "Hạ thấp người rồi chém hất từ dưới lên, vệt vàng lớn", 5, 5, 4),
    ]),
    "spear": ("Giáo", [
        ("Đâm", "Đâm thẳng giáo ra trước, vệt đâm sáng ở mũi giáo", 4, 4, 4),
        ("Đâm nhanh 2 lần", "Rút về rồi đâm hai nhát liên tiếp (cao rồi thấp)", 3, 6, 3),
        ("Lao tới đâm xuyên (kết thúc)", "Lùi chân lấy đà, lao người tới đâm dài, vệt vàng + tia sáng ở mũi", 5, 5, 4),
    ]),
    "hammer": ("Búa", [
        ("Vung ngang", "Búa vung ngang từ sau ra trước, vệt cong tím", 4, 4, 4),
        ("Bổ từ trên xuống", "Giơ búa qua đầu rồi bổ thẳng xuống trước mặt", 5, 3, 4),
        ("Nện đất (kết thúc)", "Nhảy nhẹ, giơ búa cao, nện xuống đất: lửa + sóng chấn động hai bên", 5, 4, 5),
    ]),
    "bow": ("Cung", [
        ("Bắn", "Kéo dây cung, nhắm, thả tên", 4, 3, 3),
        ("Bắn nhanh", "Rút tên và bắn nhanh, không kéo căng hết", 3, 3, 2),
        ("Tụ lực xuyên giáp (kết thúc)", "Kéo căng lâu, ánh vàng tụ ở đầu tên, thả: mũi tên phát sáng + giật lùi nhẹ", 6, 4, 4),
    ]),
    "staff": ("Trượng", [
        ("Cầu phép", "Chĩa trượng ra trước, cầu tím bắn ra", 4, 3, 3),
        ("Cầu phép nhanh", "Vung trượng nhanh, cầu nhỏ hơn", 3, 3, 2),
        ("Ba cầu phép (kết thúc)", "Giơ trượng tụ năng lượng (vòng sáng lớn dần), bắn 3 cầu tỏa quạt", 6, 4, 4),
    ]),
    "great_shield": ("Khiên Lớn", [
        ("Húc khiên", "Khiên lớn che gần hết người, bước tới húc", 4, 4, 4),
        ("Húc lần hai", "Lùi nửa bước rồi húc mạnh hơn, tia va chạm", 4, 4, 4),
        ("Lao tới đập (kết thúc)", "Lấy đà, lao tới đập khiên xuống đất: vệt vàng + sóng chấn động", 5, 5, 4),
    ]),
    "gauntlet": ("Găng Tay", [
        ("Đấm thẳng", "Tay trái đấm thẳng nhanh, tia sáng xanh ở nắm đấm", 2, 3, 3),
        ("Đấm thẳng 2", "Tay phải đấm thẳng, hơi thấp hơn", 2, 3, 3),
        ("Đấm móc", "Xoay người đấm móc ngang, vệt cong xanh", 3, 4, 3),
        ("Móc ngược lên (kết thúc)", "Hạ thấp người rồi đấm móc lên, bật nhẹ khỏi đất, vệt vàng hướng lên", 4, 4, 4),
    ]),
}

W = 1600
LEFT = 250
ROW_H = 150
HEAD_H = 170


def ghost_frames(weapon, hit, n, anim=None):
    """n reference frames sampled from the current placeholder strip."""
    p = os.path.join(ROOT, f"art/sprites/player/{anim or f'attack_{weapon}_{hit}'}.png")
    if not os.path.exists(p):
        return [None] * n
    im = Image.open(p).convert("RGBA")
    s = im.height // 64  # strips may be stored at 2x (sprite.cfg scale)
    k = im.width // (128 * s)
    out = []
    for i in range(n):
        j = min(k - 1, round(i * (k - 1) / max(1, n - 1)))
        f = im.crop(((j * 128 + 24) * s, 8 * s, (j * 128 + 120) * s, 64 * s)).resize((96 * 2, 56 * 2), Image.LANCZOS)
        a = f.getchannel("A").point(lambda v: int(v * 0.38))
        f.putalpha(a)
        out.append(f)
    return out


def sheet(weapon, title, hits):
    h = HEAD_H + ROW_H * len(hits) + 20
    img = Image.new("RGB", (W, h), BG)
    d = ImageDraw.Draw(img)
    d.text((24, 16), f"Combo {title}  ({weapon})", font=F_T, fill=GOLD)
    rules = [
        "• Nhân vật quay mặt sang PHẢI, chân luôn đứng trên vạch đất (đường kẻ ngang trong mỗi ô), cùng kích thước ở mọi khung.",
        "• Mỗi khung nằm gọn trong ô của nó; hiệu ứng (vệt chém, tia lửa...) được tràn sang ô bên cạnh một chút, nhưng nhân vật thì không.",
        "• Nền tối một màu (như các sheet boss), không vẽ bóng đổ dài, không chữ đè lên hình. Số khung đặt dưới vạch đất.",
        "• Hình mờ trong ô chỉ là gợi ý tư thế / thời điểm — vẽ lại đẹp hơn, giữ đúng thứ tự Báo trước, Ra đòn, rồi Thu đòn.",
        "• Khung cuối mỗi hàng nên gần giống khung đầu (đứng thủ) để nối đòn mượt.",
    ]
    for i, r in enumerate(rules):
        d.text((24, 58 + i * 21), r, font=F_S, fill=DIM)
    y = HEAD_H
    for hi, (name, desc, nw, ns, nr) in enumerate(hits, 1):
        n = nw + ns + nr
        d.rounded_rectangle([12, y, W - 12, y + ROW_H - 10], 8, fill=BOX, outline=(110, 80, 50), width=2)
        d.text((26, y + 10), f"{hi}. {name}", font=F_H, fill=GOLD)
        d.text((26, y + 36), f"attack_{weapon}_{hi}", font=F_N, fill=DIM)
        d.text((26, y + 54), f"– {n} frames", font=F_N, fill=DIM)
        # wrap description
        words, line, ly = desc.split(), "", y + 76
        for wd in words:
            if d.textlength(line + " " + wd, font=F_N) > LEFT - 40:
                d.text((26, ly), line.strip(), font=F_N, fill=TEXT); ly += 16; line = ""
            line += " " + wd
        d.text((26, ly), line.strip(), font=F_N, fill=TEXT)
        slot = (W - LEFT - 30) / n
        ground = y + 100
        ghosts = ghost_frames(weapon, hi, n)
        for i in range(n):
            x0 = LEFT + i * slot
            d.rectangle([x0 + 2, y + 8, x0 + slot - 2, ground + 2], outline=(70, 55, 95))
            g = ghosts[i]
            if g:
                gw = min(g.width, int(slot) + 30)
                gi = g.resize((gw, int(g.height * gw / g.width)), Image.NEAREST)
                img.paste(gi, (int(x0 + slot / 2 - gi.width / 2), int(ground - gi.height + 2)), gi)
            d.text((x0 + slot / 2 - 5, ground + 6), str(i + 1), font=F_N, fill=TEXT)
        d.line([LEFT, ground, LEFT + n * slot, ground], fill=(120, 90, 150), width=2)
        # phase brackets
        x = LEFT
        for key, cnt in (("W", nw), ("S", ns), ("R", nr)):
            col, lab = PH[key]
            x1 = x + cnt * slot
            by = ground + 28
            d.line([x + 4, by, x1 - 4, by], fill=col, width=2)
            d.line([x + 4, by - 5, x + 4, by], fill=col, width=2)
            d.line([x1 - 4, by - 5, x1 - 4, by], fill=col, width=2)
            t = f"{lab} ({int((x - LEFT) / slot) + 1}–{int((x1 - LEFT) / slot)})"
            tw = d.textlength(t, font=F_N)
            d.rectangle([(x + x1) / 2 - tw / 2 - 4, by - 8, (x + x1) / 2 + tw / 2 + 4, by + 8], fill=BOX)
            d.text(((x + x1) / 2 - tw / 2, by - 8), t, font=F_N, fill=col)
            x = x1
        y += ROW_H
    img.save(os.path.join(OUT, f"combo_{weapon}.png"))
    print("template", weapon, len(hits), "hits")


for wname, (title, hits) in WEAPONS.items():
    sheet(wname, title, hits)


# ================================================================== basic movement sheets
SEG = {"loop": ((120, 200, 255), "Lặp lại"), "start": ((240, 200, 90), "Bắt đầu"), "mid": ((255, 110, 110), "Chính"),
       "end": ((190, 150, 255), "Kết thúc"), "hold": ((120, 220, 150), "Giữ")}

MOVES = {
    "movement": ("Di chuyển", [
        ("Đứng thở", "idle", "Đứng thủ, ngực phồng lên hạ xuống, áo choàng và tóc lay nhẹ. Khung 8 nối lại khung 1.", [("loop", 8)]),
        ("Chạy", "run", "Một chu kỳ chạy đủ 2 bước (trái + phải), người hơi nghiêng tới, áo choàng bay ra sau.", [("loop", 8)]),
        ("Nhảy lên", "jump", "Khuỵu gối lấy đà, bật lên, co chân khi lên cao. 2 khung cuối giữ được lâu.", [("start", 2), ("mid", 2), ("hold", 2)]),
        ("Rơi", "fall", "Đang rơi: tay giang, áo choàng bay ngược lên trên.", [("loop", 4)]),
        ("Lướt (dash)", "dash", "Cúi người lao ngang thật nhanh, vệt mờ phía sau; khung cuối đứng lại.", [("start", 1), ("mid", 4), ("end", 1)]),
        ("Ngồi / cúi", "crouch", "Hạ thấp người (cao còn khoảng 2/3), giữ thế thủ.", [("start", 2), ("hold", 2)]),
    ]),
    "combat_states": ("Thủ, trúng đòn, phép", [
        ("Đỡ đòn", "block", "Giơ vũ khí / khiên chắn trước mặt, chân trụ vững.", [("start", 2), ("hold", 2)]),
        ("Parry", "parry", "Gạt đòn thật nhanh, tia sáng vàng ở vũ khí.", [("start", 2), ("mid", 2), ("end", 2)]),
        ("Bị đánh", "hurt", "Bị hất ra sau, mặt nhăn, áo choàng giật; rồi đứng lại.", [("mid", 2), ("end", 2)]),
        ("Choáng", "stunned", "Lảo đảo, sao xoay trên đầu.", [("loop", 6)]),
        ("Gục ngã", "dead", "Khuỵu gối rồi ngã sấp, khung cuối nằm yên.", [("start", 3), ("mid", 3), ("hold", 2)]),
        ("Dùng kỹ năng", "cast", "Giơ tay tụ năng lượng tím, phóng ra phía trước.", [("start", 3), ("mid", 3), ("end", 2)]),
        ("Tuyệt chiêu", "cast_ultimate", "Như dùng kỹ năng nhưng mạnh hơn: hào quang vàng bao quanh người.", [("start", 4), ("mid", 4), ("end", 2)]),
    ]),
}


def motion_sheet(fname, title, rows):
    h = HEAD_H + ROW_H * len(rows) + 20
    img = Image.new("RGB", (W, h), BG)
    d = ImageDraw.Draw(img)
    d.text((24, 16), f"Nhân vật: {title}  ({fname})", font=F_T, fill=GOLD)
    rules = [
        "• Cùng nhân vật với sheet kiếm dài (tóc trắng, áo choàng đỏ), quay mặt sang PHẢI, chân trên vạch đất, cùng kích thước mọi khung.",
        "• Nhân vật nằm gọn trong ô của nó; nền tối một màu, không chữ đè lên hình. Số khung đặt dưới vạch đất.",
        "• Hàng 'Lặp lại': khung cuối phải nối mượt về khung đầu. Hàng 'Giữ': các khung cuối sẽ được giữ lâu.",
        "• Không cần vẽ vũ khí khác nhau: vẽ với kiếm dài (vũ khí khác dùng chung khung di chuyển).",
        "• Hình mờ trong ô là tranh hiện tại (ít khung) — chỉ để gợi ý tư thế.",
    ]
    for i, r in enumerate(rules):
        d.text((24, 58 + i * 21), r, font=F_S, fill=DIM)
    y = HEAD_H
    for ri, (name, anim, desc, segs) in enumerate(rows, 1):
        n = sum(c for _, c in segs)
        d.rounded_rectangle([12, y, W - 12, y + ROW_H - 10], 8, fill=BOX, outline=(110, 80, 50), width=2)
        d.text((26, y + 10), f"{ri}. {name}", font=F_H, fill=GOLD)
        d.text((26, y + 36), anim, font=F_N, fill=DIM)
        d.text((26, y + 54), f"– {n} frames", font=F_N, fill=DIM)
        words, line, ly = desc.split(), "", y + 76
        for wd in words:
            if d.textlength(line + " " + wd, font=F_N) > LEFT - 40:
                d.text((26, ly), line.strip(), font=F_N, fill=TEXT); ly += 16; line = ""
            line += " " + wd
        d.text((26, ly), line.strip(), font=F_N, fill=TEXT)
        slot = min((W - LEFT - 30) / n, 150)
        ground = y + 100
        ghosts = ghost_frames(None, None, n, anim)
        for i in range(n):
            x0 = LEFT + i * slot
            d.rectangle([x0 + 2, y + 8, x0 + slot - 2, ground + 2], outline=(70, 55, 95))
            g = ghosts[i]
            if g:
                gw = min(g.width, int(slot) + 30)
                gi = g.resize((gw, int(g.height * gw / g.width)), Image.NEAREST)
                img.paste(gi, (int(x0 + slot / 2 - gi.width / 2), int(ground - gi.height + 2)), gi)
            d.text((x0 + slot / 2 - 5, ground + 6), str(i + 1), font=F_N, fill=TEXT)
        d.line([LEFT, ground, LEFT + n * slot, ground], fill=(120, 90, 150), width=2)
        x = LEFT
        start_i = 1
        for key, cnt in segs:
            col, lab = SEG[key]
            x1 = x + cnt * slot
            by = ground + 28
            d.line([x + 4, by, x1 - 4, by], fill=col, width=2)
            d.line([x + 4, by - 5, x + 4, by], fill=col, width=2)
            d.line([x1 - 4, by - 5, x1 - 4, by], fill=col, width=2)
            t = f"{lab} ({start_i}–{start_i + cnt - 1})" if cnt > 1 else f"{lab} ({start_i})"
            tw = d.textlength(t, font=F_N)
            d.rectangle([(x + x1) / 2 - tw / 2 - 4, by - 8, (x + x1) / 2 + tw / 2 + 4, by + 8], fill=BOX)
            d.text(((x + x1) / 2 - tw / 2, by - 8), t, font=F_N, fill=col)
            x = x1
            start_i += cnt
        y += ROW_H
    img.save(os.path.join(OUT, f"hero_{fname}.png"))
    print("template", fname, len(rows), "rows")


for fname, (title, rows) in MOVES.items():
    motion_sheet(fname, title, rows)
