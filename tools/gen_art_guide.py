#!/usr/bin/env python3
"""Builds the art guide from the captures of tests/art_reference.tscn:
  docs/art_ref/<group>/<name>.png   one enlarged image per animation, with
                                    the file name to draw written under it
  docs/art_ref/<group>.png          overview sheet per group
  docs/ART_GUIDE.md                 the full list (Vietnamese)
Run the capture scene first (see tests/art_reference.gd)."""
import json, os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
RAW = os.path.join(ROOT, "build/art_ref")
OUT = os.path.join(ROOT, "docs/art_ref")
FONT = ImageFont.truetype("/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf", 15)
FONT_S = ImageFont.truetype("/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf", 13)
man = json.load(open(os.path.join(RAW, "manifest.json")))
data = json.load(open(os.path.join(RAW, "data.json")))

# --- separate enlarged images + overview sheets ------------------------------------
TARGET = {"player": "art/sprites/player/", "weapon": "art/sprites/player/", "skill": "art/sprites/skills/",
          "projectile": "art/sprites/", "object": "(chưa gắn)"}
groups = {}
for m in man:
    groups.setdefault(m["group"], []).append(m)
for g, items in groups.items():
    os.makedirs(os.path.join(OUT, g), exist_ok=True)
    cells = []
    for m in items:
        im = Image.open(os.path.join(RAW, "raw", m["file"])).convert("RGB")
        k = 3 if im.width <= 160 else 2  # same zoom for a whole group
        im = im.resize((im.width * k, im.height * k), Image.NEAREST)
        if g.startswith("enemy_"):
            target = "art/sprites/%s/%s" % (g[6:], m["label"])
        elif g == "skill":
            target = "%s (%s)" % (m["label"], m["name"])
        elif g == "object":
            target = m["label"]
        else:
            target = TARGET.get(g, "") + m["label"]
        card = Image.new("RGB", (max(im.width, 300), im.height + 30), (16, 12, 26))
        card.paste(im, ((card.width - im.width) // 2, 0))
        d = ImageDraw.Draw(card)
        d.text((8, im.height + 6), target, font=FONT, fill=(240, 200, 120))
        card.save(os.path.join(OUT, g, m["name"] + ".png"))
        cells.append(card)
    cols = 4 if g not in ("skill",) else 3
    cw = max(c.width for c in cells)
    ch = max(c.height for c in cells)
    rows = (len(cells) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * (cw + 8) + 8, rows * (ch + 8) + 8), (40, 32, 58))
    for i, c in enumerate(cells):
        sheet.paste(c, (8 + (i % cols) * (cw + 8), 8 + (i // cols) * (ch + 8)))
    if sheet.width > 1800:
        s = 1800 / sheet.width
        sheet = sheet.resize((1800, int(sheet.height * s)), Image.NEAREST)
    sheet.save(os.path.join(OUT, g + ".png"))

# --- markdown -------------------------------------------------------------------------
def img(g, n):
    return f"![{n}](art_ref/{g}/{n}.png)"


L = []
w = L.append
w("# Hướng dẫn vẽ hình cho game (Tháp Thần)\n")
w("Tài liệu này liệt kê **mọi animation, kỹ năng, quái, đạn, icon** cần hình, kèm ảnh minh họa chụp từ game "
  "(hình tạm hiện tại) để bạn biết mỗi động tác trông thế nào và đánh trúng tới đâu. "
  "Mỗi ảnh minh họa là một file riêng trong `docs/art_ref/<nhóm>/` (có ghi tên file cần vẽ ở dưới), "
  "và có ảnh tổng hợp từng nhóm `docs/art_ref/<nhóm>.png`.\n")
w("Tạo lại tài liệu (sau khi thêm kỹ năng/quái mới):\n")
w("```bash\nflatpak run org.godotengine.Godot --path . --resolution 32x32 --position 6000,6000 res://tests/art_reference.tscn\npython3 tools/gen_art_guide.py\n```\n")
w("## 1. Cách đưa hình vào game\n")
w("- Mỗi animation là **1 file PNG dạng dải ngang** (các khung xếp từ trái sang phải, cùng kích thước). "
  "Ví dụ `idle.png` 6 khung 96×64 → ảnh 576×64.")
w("- Đặt vào `art/sprites/<tên bộ>/<tên animation>.png`. Mở game là dùng ngay; thiếu file nào game vẫn dùng hình tạm.")
w("- **Vẽ 1:1 với pixel của game** (màn hình game 640×360, cửa sổ phóng to 2 lần). Nhân vật chính cao khoảng 26 px.")
w("- Vẽ nhân vật **quay mặt sang phải**; game tự lật khi quay trái.")
w("- Mặc định khung vuông (rộng = cao) và **chân nhân vật ở giữa cạnh dưới**. Khung khác thì thêm file `sprite.cfg` trong thư mục bộ hình:\n")
w("```ini\n[sheet]\ncell_w=96\ncell_h=64\norigin_x=48   ; điểm chân, tính từ góc trái trên của khung\norigin_y=64\n\n[fps]          ; tùy chọn: tốc độ riêng từng animation\nattack_hammer_3=10\n\n[loop]         ; tùy chọn: có lặp hay không\ndash=false\n```\n")
w("- Tốc độ mặc định (khung/giây): idle 6, run 10, walk 8, jump/fall 8, dash 14, attack 14, parry 16, hurt 10, dead 8, cast 12, fly 10. "
  "Lặp mặc định: idle, run, walk, jump, fall, crouch, block, stunned, fly. "
  "**Đòn đánh tự co giãn cho khớp thời gian vung thật**, nên số khung tùy bạn (4–8 là đẹp).")
w("- Game tìm animation theo **thứ tự dự phòng**: ví dụ `attack_hammer_2` → `attack_hammer` → `attack_2` → `attack`. "
  "Bạn có thể vẽ ít trước (chỉ `attack.png`) rồi thêm dần.\n")
w("### Kích thước khung gợi ý\n")
w("| Bộ hình (thư mục) | Khung (rộng×cao) | Ghi chú |\n|---|---|---|")
w("| `player` | 96×64, chân ở (48,64) | rộng để chứa tầm vung vũ khí dài (giáo, búa) |")
w("| `goblin_warrior`, `goblin_archer`, `goblin_mage` | 64×48 | thân cao ~24 px |")
w("| `lizard_hatchling` | 48×32 | |")
w("| `ogre` | 128×96 | thân cao ~42 px, boss |")
w("| `lizard_king` | 160×112 | thân cao ~36 px + đuôi dài, boss |")
w("| `projectiles/<tên>` | 16×16 (`fly.png`) | vẽ bay sang phải, game tự xoay theo hướng bay |")
w("| `skills/<id>` | `effect.png`: vuông, cỡ theo vùng ảnh hưởng · `fly.png`: 16–24 px | hiệu ứng vẽ **lấy tâm ở giữa** |")
w("| Icon kỹ năng `art/icons/skills/<id>.png` | 20×20 | hiện trong ô U/I/O/P |")
w("| Icon đồ `art/icons/items/<id>.png` | 16×16 (hoặc 32×32) | túi đồ, thẻ vũ khí, HUD |\n")

# player
w("## 2. Nhân vật chính (`art/sprites/player/`)\n")
w(f"Tổng quan: ![player](art_ref/player.png)\n")
PL = [("idle", "đứng yên, thở nhẹ", "4–6", "có"), ("run", "chạy", "6–8", "có"), ("jump", "đang bay lên (gồm nhảy lần 2)", "2–3", "có"),
      ("fall", "đang rơi", "2", "có"), ("crouch", "cúi (thấp còn 16 px, né tên bay cao)", "2–4", "có"),
      ("dash", "lướt 8 hướng (có thể thêm vệt mờ)", "3–5", "không"), ("parry", "parry: vung đỡ đúng lúc (vòng sáng vàng)", "3–4", "không"),
      ("parry_whiff", "parry trượt: khựng lại 0.3 giây", "3", "không"), ("block", "giơ khiên đỡ (chỉ Kiếm+khiên, Khiên lớn); có thể vẽ `block_sword_shield`, `block_great_shield`", "2", "có"),
      ("hurt", "bị đánh trúng, giật lùi", "2–3", "không"), ("stunned", "choáng (sao quay trên đầu do game vẽ thêm)", "4", "có"),
      ("dead", "gục ngã", "6–8", "không"), ("cast", "tung kỹ năng; có thể vẽ riêng `cast_ultimate` (P) và `cast_<id kỹ năng>`", "4–6", "không")]
w("| File | Động tác | Số khung gợi ý | Lặp | Minh họa |\n|---|---|---|---|---|")
for f, desc, n, loop in PL:
    w(f"| `{f}.png` | {desc} | {n} | {loop} | {img('player', f)} |")
w("\n### Đòn đánh theo vũ khí\n")
w("Tên file: `attack_<vũ khí>_<đòn trong combo>.png`. Ảnh minh họa chụp lúc vùng trúng đòn (ô trắng mờ) đang bật, "
  "cho thấy **tầm với** của mỗi đòn.\n")
w("| Vũ khí | Thư mục tên | Combo | Thời gian 1 đòn (giây) | File cần vẽ | Minh họa |\n|---|---|---|---|---|---|")
for wd in data["weapons"]:
    files = ", ".join(f"`attack_{wd['type']}_{i+1}.png`" for i in range(wd["combo"]))
    pics = " ".join(img("weapon", f"{wd['type']}_{i+1}") for i in range(wd["combo"]))
    note = " (bắn tên)" if wd["type"] == "bow" else " (bắn phép)" if wd["type"] == "staff" else ""
    w(f"| {wd['name']}{note} | `{wd['type']}` | {wd['combo']} | {wd['duration']:.2f} | {files} | {pics} |")

# skills
w("\n## 3. Kỹ năng (22)\n")
w("Mỗi kỹ năng có thể có: **icon** `art/icons/skills/<id>.png` (20×20), **hiệu ứng** trong `art/sprites/skills/<id>/`, "
  "và (tùy chọn) động tác riêng của nhân vật `art/sprites/player/cast_<id>.png`.\n")
w(f"Tổng quan: ![skills](art_ref/skill.png)\n")
KIND = {"projectile": "Đạn bay → `fly.png`", "area_burst": "Nổ vùng tròn → `effect.png`", "self_buff": "Hào quang quanh người → `effect.png`",
        "dash_strike": "Lướt chém → `effect.png` (vệt lướt)"}
w("| id | Tên | Nguồn | Loại hiệu ứng / file | Ghi chú | Mô tả | Minh họa |\n|---|---|---|---|---|---|---|")
for s in data["skills"]:
    notes = []
    if s["ultimate"]:
        notes.append("**Tuyệt chiêu (P)**")
    if s["count"] > 1:
        notes.append(f"{s['count']} viên")
    if s["from_sky"]:
        notes.append("rơi từ trời")
    if s["radius"] > 0:
        notes.append(f"bán kính {int(s['radius'])} px → effect ~{int(s['radius']*2)}×{int(s['radius']*2)}")
    notes.append(f"màu tạm #{s['color']}")
    w(f"| `{s['id']}` | {s['name']} | {s['source']} | {KIND.get(s['effect'], s['effect'])} | {', '.join(notes)} | {s['desc']} | {img('skill', s['id'])} |")

# enemies
w("\n## 4. Quái và boss\n")
w("Mỗi quái: `idle` (đứng, lặp), `walk` (đi, lặp), `hurt` (trúng đòn), `stunned` (choáng, lặp), `dead` (chết). "
  "Mỗi đòn đánh có 2–3 file: `<id>_windup.png` (**tư thế báo trước** — giữ suốt thời gian báo trước, đây là lúc người chơi đọc đòn), "
  "`<id>.png` (ra đòn), `<id>_recovery.png` (thu đòn, tùy chọn). Thiếu `_windup`/`_recovery` thì game dùng `<id>.png`, thiếu nữa thì dùng `attack.png`.\n")
for e in data["enemies"]:
    w(f"### {e['name']} (`art/sprites/{e['id']}/`){' — BOSS' if e['boss'] else ''}\n")
    w(f"Tổng quan: ![{e['id']}](art_ref/enemy_{e['id']}.png)\n")
    w("| Trạng thái | Minh họa |\n|---|---|")
    for st in ["idle", "hurt", "stunned", "dead"]:
        w(f"| `{st}.png` | {img('enemy_' + e['id'], st)} |")
    w("\n| Đòn (id) | Báo trước / ra đòn / thu (giây) | Parry | Đỡ | Kiểu | Báo trước | Ra đòn |\n|---|---|---|---|---|---|---|")
    for a in e["attacks"]:
        kind = []
        if a["leap"]: kind.append("nhảy đè")
        if a["lunge"]: kind.append("lao tới")
        if a["projectile"]: kind.append(f"bắn `{a['projectile']}`")
        if a["rain"]: kind.append("mưa từ trên đầu người chơi")
        if a["summon"]: kind.append("triệu hồi")
        if a["heal"]: kind.append("hồi máu")
        if a["rage_only"]: kind.append("chỉ khi cuồng nộ")
        if a["is_rage_attack"]: kind.append("gầm khi sang giai đoạn 2")
        if a["min_difficulty"] > 0: kind.append("từ độ khó " + ["Dễ", "Thường", "Khó", "Địa ngục"][a["min_difficulty"]])
        w(f"| `{a['id']}` | {a['windup']:.2f} / {a['active']:.2f} / {a['recovery']:.2f} | {'có' if a['parry'] else 'không'} | {'có' if a['block'] else 'không'} | "
          f"{', '.join(kind) or 'cận chiến'} | {img('enemy_' + e['id'], a['id'] + '_windup')} | {img('enemy_' + e['id'], a['id'])} |")
    w("")

# projectiles
w("## 5. Đạn (`art/sprites/projectiles/<tên>/fly.png`)\n")
PROJ = {"arrow": "tên của người chơi (cung)", "poison_arrow": "tên tẩm độc (bẫy Tầng 2)", "magic_bolt": "phép của gậy",
        "goblin_arrow": "tên Goblin cung thủ", "arcane_orb": "cầu phép Goblin pháp sư", "acid_glob": "axit / mưa độc của Vua Thằn Lằn",
        "shockwave": "sóng chấn động chạy trên mặt đất (Ogre, Vua Thằn Lằn)"}
w("| Tên | Dùng cho | Minh họa |\n|---|---|---|")
for k, v in PROJ.items():
    w(f"| `{k}` | {v} | {img('projectile', k)} |")
w("\nTên bẫy ở Tầng 1 dùng `arrow`. Vẽ hướng bay **sang phải**, lặp (2–4 khung).\n")

# objects
w("## 6. Vật thể trong màn (chưa có chỗ gắn hình)\n")
w("Các vật dưới đây hiện vẽ bằng code. Khi bạn có hình, báo tôi để gắn (giống cách gắn nhân vật):\n")
w("| Vật | Gợi ý | Minh họa |\n|---|---|---|")
for k, v in [("campfire", "lửa trại, lửa lặp 4–6 khung"), ("chest", "rương đóng"), ("chest_open", "rương mở"),
             ("exit_portal", "cổng ra (Tầng 1–2), lặp"), ("spikes", "gai (tile 8 px lặp ngang)"), ("training_dummy", "hình nộm phòng tập")]:
    w(f"| {k} | {v} | {img('object', k)} |")

# icons
w("\n## 7. Icon đồ (`art/icons/items/<id>.png`, 16×16 hoặc 32×32)\n")
w("| id | Tên | Loại |\n|---|---|---|")
for it in data["items"]:
    w(f"| `{it['id']}` | {it['name']} | {it['slot']}{' · Anh Hùng' if it['hero'] else ''} |")
w("\nIcon thần (cho màn chọn buff) — chưa có chỗ gắn, báo tôi khi có: " + ", ".join(f"`{g['id']}` ({g['name']})" for g in data["gods"]) + ".\n")
w("## 8. Đã có sẵn bằng hình vẽ code (không bắt buộc vẽ lại)\n")
w("Menu chính, màn chọn/tạo nhân vật, HUD, nền lâu đài: sinh bởi `tools/gen_menu_art.py`, `tools/gen_ui_art.py`, `tools/gen_ingame_art.py`. "
  "Muốn thay bằng hình vẽ tay thì lưu đè đúng tên và kích thước file trong `ui/main_menu/art/`, `ui/common/art/`, `ui/hud/art/`, `floors/base/art/`.\n")
open(os.path.join(ROOT, "docs/ART_GUIDE.md"), "w").write("\n".join(L))
print("guide ok:", sum(len(v) for v in groups.values()), "images")
