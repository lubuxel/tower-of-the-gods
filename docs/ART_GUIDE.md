# Hướng dẫn vẽ hình cho game (Tháp Thần)

Tài liệu này liệt kê **mọi animation, kỹ năng, quái, đạn, icon** cần hình, kèm ảnh minh họa chụp từ game (hình tạm hiện tại) để bạn biết mỗi động tác trông thế nào và đánh trúng tới đâu. Mỗi ảnh minh họa là một file riêng trong `docs/art_ref/<nhóm>/` (có ghi tên file cần vẽ ở dưới), và có ảnh tổng hợp từng nhóm `docs/art_ref/<nhóm>.png`.

Tạo lại tài liệu (sau khi thêm kỹ năng/quái mới):

```bash
flatpak run org.godotengine.Godot --path . --resolution 32x32 --position 6000,6000 res://tests/art_reference.tscn
python3 tools/gen_art_guide.py
```

## 1. Cách đưa hình vào game

- Mỗi animation là **1 file PNG dạng dải ngang** (các khung xếp từ trái sang phải, cùng kích thước). Ví dụ `idle.png` 6 khung 96×64 → ảnh 576×64.
- Đặt vào `art/sprites/<tên bộ>/<tên animation>.png`. Mở game là dùng ngay; thiếu file nào game vẫn dùng hình tạm.
- **Vẽ 1:1 với pixel của game** (màn hình game 640×360, cửa sổ phóng to 2 lần). Nhân vật chính cao khoảng 26 px.
- Vẽ nhân vật **quay mặt sang phải**; game tự lật khi quay trái.
- Mặc định khung vuông (rộng = cao) và **chân nhân vật ở giữa cạnh dưới**. Khung khác thì thêm file `sprite.cfg` trong thư mục bộ hình:

```ini
[sheet]
cell_w=96
cell_h=64
origin_x=48   ; điểm chân, tính từ góc trái trên của khung
origin_y=64

[fps]          ; tùy chọn: tốc độ riêng từng animation
attack_hammer_3=10

[loop]         ; tùy chọn: có lặp hay không
dash=false
```

- Tốc độ mặc định (khung/giây): idle 6, run 10, walk 8, jump/fall 8, dash 14, attack 14, parry 16, hurt 10, dead 8, cast 12, fly 10. Lặp mặc định: idle, run, walk, jump, fall, crouch, block, stunned, fly. **Đòn đánh tự co giãn cho khớp thời gian vung thật**, nên số khung tùy bạn (4–8 là đẹp).
- Game tìm animation theo **thứ tự dự phòng**: ví dụ `attack_hammer_2` → `attack_hammer` → `attack_2` → `attack`. Bạn có thể vẽ ít trước (chỉ `attack.png`) rồi thêm dần.

### Kích thước khung gợi ý

| Bộ hình (thư mục) | Khung (rộng×cao) | Ghi chú |
|---|---|---|
| `player` | 96×64, chân ở (48,64) | rộng để chứa tầm vung vũ khí dài (giáo, búa) |
| `goblin_warrior`, `goblin_archer`, `goblin_mage` | 64×48 | thân cao ~24 px |
| `lizard_hatchling` | 48×32 | |
| `ogre` | 128×96 | thân cao ~42 px, boss |
| `lizard_king` | 160×112 | thân cao ~36 px + đuôi dài, boss |
| `projectiles/<tên>` | 16×16 (`fly.png`) | vẽ bay sang phải, game tự xoay theo hướng bay |
| `skills/<id>` | `effect.png`: vuông, cỡ theo vùng ảnh hưởng · `fly.png`: 16–24 px | hiệu ứng vẽ **lấy tâm ở giữa** |
| Icon kỹ năng `art/icons/skills/<id>.png` | 20×20 | hiện trong ô U/I/O/P |
| Icon đồ `art/icons/items/<id>.png` | 16×16 (hoặc 32×32) | túi đồ, thẻ vũ khí, HUD |

## 2. Nhân vật chính (`art/sprites/player/`)

Tổng quan: ![player](art_ref/player.png)

| File | Động tác | Số khung gợi ý | Lặp | Minh họa |
|---|---|---|---|---|
| `idle.png` | đứng yên, thở nhẹ | 4–6 | có | ![idle](art_ref/player/idle.png) |
| `run.png` | chạy | 6–8 | có | ![run](art_ref/player/run.png) |
| `jump.png` | đang bay lên (gồm nhảy lần 2) | 2–3 | có | ![jump](art_ref/player/jump.png) |
| `fall.png` | đang rơi | 2 | có | ![fall](art_ref/player/fall.png) |
| `crouch.png` | cúi (thấp còn 16 px, né tên bay cao) | 2–4 | có | ![crouch](art_ref/player/crouch.png) |
| `dash.png` | lướt 8 hướng (có thể thêm vệt mờ) | 3–5 | không | ![dash](art_ref/player/dash.png) |
| `parry.png` | parry: vung đỡ đúng lúc (vòng sáng vàng) | 3–4 | không | ![parry](art_ref/player/parry.png) |
| `parry_whiff.png` | parry trượt: khựng lại 0.3 giây | 3 | không | ![parry_whiff](art_ref/player/parry_whiff.png) |
| `block.png` | giơ khiên đỡ (chỉ Kiếm+khiên, Khiên lớn); có thể vẽ `block_sword_shield`, `block_great_shield` | 2 | có | ![block](art_ref/player/block.png) |
| `hurt.png` | bị đánh trúng, giật lùi | 2–3 | không | ![hurt](art_ref/player/hurt.png) |
| `stunned.png` | choáng (sao quay trên đầu do game vẽ thêm) | 4 | có | ![stunned](art_ref/player/stunned.png) |
| `dead.png` | gục ngã | 6–8 | không | ![dead](art_ref/player/dead.png) |
| `cast.png` | tung kỹ năng; có thể vẽ riêng `cast_ultimate` (P) và `cast_<id kỹ năng>` | 4–6 | không | ![cast](art_ref/player/cast.png) |

### Đòn đánh theo vũ khí

Tên file: `attack_<vũ khí>_<đòn trong combo>.png`. Ảnh minh họa chụp lúc vùng trúng đòn (ô trắng mờ) đang bật, cho thấy **tầm với** của mỗi đòn.

| Vũ khí | Thư mục tên | Combo | Thời gian 1 đòn (giây) | File cần vẽ | Minh họa |
|---|---|---|---|---|---|
| Kiếm dài | `longsword` | 3 | 0.36 | `attack_longsword_1.png`, `attack_longsword_2.png`, `attack_longsword_3.png` | ![longsword_1](art_ref/weapon/longsword_1.png) ![longsword_2](art_ref/weapon/longsword_2.png) ![longsword_3](art_ref/weapon/longsword_3.png) |
| Kiếm và khiên | `sword_shield` | 3 | 0.30 | `attack_sword_shield_1.png`, `attack_sword_shield_2.png`, `attack_sword_shield_3.png` | ![sword_shield_1](art_ref/weapon/sword_shield_1.png) ![sword_shield_2](art_ref/weapon/sword_shield_2.png) ![sword_shield_3](art_ref/weapon/sword_shield_3.png) |
| Giáo | `spear` | 3 | 0.40 | `attack_spear_1.png`, `attack_spear_2.png`, `attack_spear_3.png` | ![spear_1](art_ref/weapon/spear_1.png) ![spear_2](art_ref/weapon/spear_2.png) ![spear_3](art_ref/weapon/spear_3.png) |
| Búa | `hammer` | 3 | 0.62 | `attack_hammer_1.png`, `attack_hammer_2.png`, `attack_hammer_3.png` | ![hammer_1](art_ref/weapon/hammer_1.png) ![hammer_2](art_ref/weapon/hammer_2.png) ![hammer_3](art_ref/weapon/hammer_3.png) |
| Cung (bắn tên) | `bow` | 1 | 0.42 | `attack_bow_1.png` | ![bow_1](art_ref/weapon/bow_1.png) |
| Gậy (bắn phép) | `staff` | 1 | 0.45 | `attack_staff_1.png` | ![staff_1](art_ref/weapon/staff_1.png) |
| Khiên lớn | `great_shield` | 2 | 0.45 | `attack_great_shield_1.png`, `attack_great_shield_2.png` | ![great_shield_1](art_ref/weapon/great_shield_1.png) ![great_shield_2](art_ref/weapon/great_shield_2.png) |
| Găng tay | `gauntlet` | 4 | 0.18 | `attack_gauntlet_1.png`, `attack_gauntlet_2.png`, `attack_gauntlet_3.png`, `attack_gauntlet_4.png` | ![gauntlet_1](art_ref/weapon/gauntlet_1.png) ![gauntlet_2](art_ref/weapon/gauntlet_2.png) ![gauntlet_3](art_ref/weapon/gauntlet_3.png) ![gauntlet_4](art_ref/weapon/gauntlet_4.png) |

## 3. Kỹ năng (22)

Mỗi kỹ năng có thể có: **icon** `art/icons/skills/<id>.png` (20×20), **hiệu ứng** trong `art/sprites/skills/<id>/`, và (tùy chọn) động tác riêng của nhân vật `art/sprites/player/cast_<id>.png`.

Tổng quan: ![skills](art_ref/skill.png)

| id | Tên | Nguồn | Loại hiệu ứng / file | Ghi chú | Mô tả | Minh họa |
|---|---|---|---|---|---|---|
| `agi_haste` | Tăng Tốc | Rèn luyện Nhanh nhẹn | Hào quang quanh người → `effect.png` | màu tạm #5ccf6a | +30% tốc chạy và +25% tốc đánh trong 6 giây. | ![agi_haste](art_ref/skill/agi_haste.png) |
| `agi_knives` | Mưa Dao | Rèn luyện Nhanh nhẹn | Đạn bay → `fly.png` | 3 viên, màu tạm #9be8a5 | Ném 3 con dao hình quạt. | ![agi_knives](art_ref/skill/agi_knives.png) |
| `agi_slash` | Lướt Chém | Rèn luyện Nhanh nhẹn | Lướt chém → `effect.png` (vệt lướt) | màu tạm #5ccf6a | Lướt tới chém mọi thứ trên đường. | ![agi_slash](art_ref/skill/agi_slash.png) |
| `blood_rite` | Huyết Tế | Huyết Thần | Nổ vùng tròn → `effect.png` | bán kính 46 px → effect ~92×92, màu tạm #c0203a | Trả 15% máu: vụ nổ lớn quanh bạn. | ![blood_rite](art_ref/skill/blood_rite.png) |
| `chaos_rift` | Vết Nứt Hỗn Mang | Thần Hỗn Mang | Nổ vùng tròn → `effect.png` | bán kính 48 px → effect ~96×96, màu tạm #b35cff | Một vết nứt mở ra phía trước rồi phát nổ. | ![chaos_rift](art_ref/skill/chaos_rift.png) |
| `death_reaper` | Lưỡi Hái Tử Thần | Thần Chết | Lướt chém → `effect.png` (vệt lướt) | **Tuyệt chiêu (P)**, màu tạm #8a8aa0 | Lướt xuyên kẻ địch gây 500% sát thương. | ![death_reaper](art_ref/skill/death_reaper.png) |
| `earth_quake` | Địa Chấn | Thần Đất | Nổ vùng tròn → `effect.png` | bán kính 56 px → effect ~112×112, màu tạm #c08a3e | Rung chuyển mặt đất quanh bạn, làm choáng kẻ địch. | ![earth_quake](art_ref/skill/earth_quake.png) |
| `earth_skin` | Giáp Đá | Thần Đất | Hào quang quanh người → `effect.png` | màu tạm #d6a86a | +60 giáp trong 6 giây. | ![earth_skin](art_ref/skill/earth_skin.png) |
| `fate_coin` | Đồng Xu Định Mệnh | Thần Vận Mệnh | Hào quang quanh người → `effect.png` | màu tạm #ffd36b | +30% tỉ lệ chí mạng trong 6 giây. | ![fate_coin](art_ref/skill/fate_coin.png) |
| `greed_rain` | Mưa Vàng | Thần Tham Lam | Đạn bay → `fly.png` | 4 viên, rơi từ trời, màu tạm #ffd36b | Mưa đồng vàng trút xuống kẻ địch. | ![greed_rain](art_ref/skill/greed_rain.png) |
| `int_bolt` | Tia Phép | Rèn luyện Trí tuệ | Đạn bay → `fly.png` | màu tạm #6aa8ff | Tia phép nhanh (200% sát thương). | ![int_bolt](art_ref/skill/int_bolt.png) |
| `int_frost` | Vòng Băng | Rèn luyện Trí tuệ | Nổ vùng tròn → `effect.png` | bán kính 56 px → effect ~112×112, màu tạm #9fd8ff | Vòng băng làm chậm kẻ địch. | ![int_frost](art_ref/skill/int_frost.png) |
| `int_heal` | Hồi Phục | Rèn luyện Trí tuệ | Hào quang quanh người → `effect.png` | màu tạm #7affb0 | Hồi 30% máu và xóa hiệu ứng xấu. | ![int_heal](art_ref/skill/int_heal.png) |
| `shadow_step` | Ảnh Bộ | Thần Bóng Tối | Lướt chém → `effect.png` (vệt lướt) | màu tạm #6a5a9e | Lướt xuyên qua kẻ địch. | ![shadow_step](art_ref/skill/shadow_step.png) |
| `str_iron` | Thân Thép | Rèn luyện Sức mạnh | Hào quang quanh người → `effect.png` | màu tạm #ff9f7a | +50 giáp trong 5 giây. | ![str_iron](art_ref/skill/str_iron.png) |
| `str_roar` | Tiếng Gầm | Rèn luyện Sức mạnh | Hào quang quanh người → `effect.png` | màu tạm #ff7a5c | +25% sát thương trong 6 giây. | ![str_roar](art_ref/skill/str_roar.png) |
| `str_slam` | Đập Đất | Rèn luyện Sức mạnh | Nổ vùng tròn → `effect.png` | bán kính 40 px → effect ~80×80, màu tạm #ff7a5c | Đập đất làm choáng kẻ địch gần. | ![str_slam](art_ref/skill/str_slam.png) |
| `war_cry` | Tiếng Thét Chiến Trận | Thần Chiến Tranh | Hào quang quanh người → `effect.png` | màu tạm #ff7a5c | +30% sát thương trong 6 giây. | ![war_cry](art_ref/skill/war_cry.png) |
| `war_judgment` | Phán Quyết Chiến Thần | Thần Chiến Tranh | Nổ vùng tròn → `effect.png` | **Tuyệt chiêu (P)**, bán kính 52 px → effect ~104×104, màu tạm #ff5a3a | Vụ nổ lớn trước mặt (400% sát thương). | ![war_judgment](art_ref/skill/war_judgment.png) |
| `wind_blades` | Lưỡi Gió | Thần Gió | Đạn bay → `fly.png` | 3 viên, màu tạm #8ff0c8 | 3 lưỡi gió xuyên thấu. | ![wind_blades](art_ref/skill/wind_blades.png) |
| `wisdom_fireball` | Cầu Lửa | Thần Tri Thức | Đạn bay → `fly.png` | màu tạm #ff9f40 | Cầu lửa bay chậm (250% sát thương phép). | ![wisdom_fireball](art_ref/skill/wisdom_fireball.png) |
| `wisdom_meteor` | Mưa Thiên Thạch | Thần Tri Thức | Đạn bay → `fly.png` | **Tuyệt chiêu (P)**, 5 viên, rơi từ trời, màu tạm #ff6a2a | 5 thiên thạch rơi xuống phía trước. | ![wisdom_meteor](art_ref/skill/wisdom_meteor.png) |

## 4. Quái và boss

Mỗi quái: `idle` (đứng, lặp), `walk` (đi, lặp), `hurt` (trúng đòn), `stunned` (choáng, lặp), `dead` (chết). Mỗi đòn đánh có 2–3 file: `<id>_windup.png` (**tư thế báo trước** — giữ suốt thời gian báo trước, đây là lúc người chơi đọc đòn), `<id>.png` (ra đòn), `<id>_recovery.png` (thu đòn, tùy chọn). Thiếu `_windup`/`_recovery` thì game dùng `<id>.png`, thiếu nữa thì dùng `attack.png`.

### Ogre (`art/sprites/ogre/`) — BOSS

Tổng quan: ![ogre](art_ref/enemy_ogre.png)

| Trạng thái | Minh họa |
|---|---|
| `idle.png` | ![idle](art_ref/enemy_ogre/idle.png) |
| `hurt.png` | ![hurt](art_ref/enemy_ogre/hurt.png) |
| `stunned.png` | ![stunned](art_ref/enemy_ogre/stunned.png) |
| `dead.png` | ![dead](art_ref/enemy_ogre/dead.png) |

| Đòn (id) | Báo trước / ra đòn / thu (giây) | Parry | Đỡ | Kiểu | Báo trước | Ra đòn |
|---|---|---|---|---|---|---|
| `club_swing` | 0.55 / 0.15 / 0.45 | có | có | cận chiến | ![club_swing_windup](art_ref/enemy_ogre/club_swing_windup.png) | ![club_swing](art_ref/enemy_ogre/club_swing.png) |
| `ground_slam` | 0.85 / 0.12 / 0.80 | không | có | bắn `shockwave` | ![ground_slam_windup](art_ref/enemy_ogre/ground_slam_windup.png) | ![ground_slam](art_ref/enemy_ogre/ground_slam.png) |
| `charge` | 0.75 / 1.10 / 0.90 | có | có | lao tới | ![charge_windup](art_ref/enemy_ogre/charge_windup.png) | ![charge](art_ref/enemy_ogre/charge.png) |
| `leap_slam` | 0.60 / 1.40 / 0.90 | không | có | nhảy đè, bắn `shockwave`, từ độ khó Khó | ![leap_slam_windup](art_ref/enemy_ogre/leap_slam_windup.png) | ![leap_slam](art_ref/enemy_ogre/leap_slam.png) |
| `rage_slam` | 0.60 / 0.12 / 0.70 | không | có | bắn `shockwave`, chỉ khi cuồng nộ | ![rage_slam_windup](art_ref/enemy_ogre/rage_slam_windup.png) | ![rage_slam](art_ref/enemy_ogre/rage_slam.png) |

### Goblin Chiến Binh (`art/sprites/goblin_warrior/`)

Tổng quan: ![goblin_warrior](art_ref/enemy_goblin_warrior.png)

| Trạng thái | Minh họa |
|---|---|
| `idle.png` | ![idle](art_ref/enemy_goblin_warrior/idle.png) |
| `hurt.png` | ![hurt](art_ref/enemy_goblin_warrior/hurt.png) |
| `stunned.png` | ![stunned](art_ref/enemy_goblin_warrior/stunned.png) |
| `dead.png` | ![dead](art_ref/enemy_goblin_warrior/dead.png) |

| Đòn (id) | Báo trước / ra đòn / thu (giây) | Parry | Đỡ | Kiểu | Báo trước | Ra đòn |
|---|---|---|---|---|---|---|
| `gob_slash` | 0.42 / 0.12 / 0.40 | có | có | cận chiến | ![gob_slash_windup](art_ref/enemy_goblin_warrior/gob_slash_windup.png) | ![gob_slash](art_ref/enemy_goblin_warrior/gob_slash.png) |
| `gob_rush` | 0.55 / 0.30 / 0.50 | có | có | lao tới | ![gob_rush_windup](art_ref/enemy_goblin_warrior/gob_rush_windup.png) | ![gob_rush](art_ref/enemy_goblin_warrior/gob_rush.png) |
| `gob_frenzy` | 0.28 / 0.10 / 0.25 | có | có | từ độ khó Khó | ![gob_frenzy_windup](art_ref/enemy_goblin_warrior/gob_frenzy_windup.png) | ![gob_frenzy](art_ref/enemy_goblin_warrior/gob_frenzy.png) |

### Goblin Cung Thủ (`art/sprites/goblin_archer/`)

Tổng quan: ![goblin_archer](art_ref/enemy_goblin_archer.png)

| Trạng thái | Minh họa |
|---|---|
| `idle.png` | ![idle](art_ref/enemy_goblin_archer/idle.png) |
| `hurt.png` | ![hurt](art_ref/enemy_goblin_archer/hurt.png) |
| `stunned.png` | ![stunned](art_ref/enemy_goblin_archer/stunned.png) |
| `dead.png` | ![dead](art_ref/enemy_goblin_archer/dead.png) |

| Đòn (id) | Báo trước / ra đòn / thu (giây) | Parry | Đỡ | Kiểu | Báo trước | Ra đòn |
|---|---|---|---|---|---|---|
| `gob_shot` | 0.70 / 0.10 / 0.45 | có | có | bắn `goblin_arrow` | ![gob_shot_windup](art_ref/enemy_goblin_archer/gob_shot_windup.png) | ![gob_shot](art_ref/enemy_goblin_archer/gob_shot.png) |
| `gob_poison_volley` | 0.90 / 0.10 / 0.60 | có | có | bắn `goblin_arrow`, từ độ khó Khó | ![gob_poison_volley_windup](art_ref/enemy_goblin_archer/gob_poison_volley_windup.png) | ![gob_poison_volley](art_ref/enemy_goblin_archer/gob_poison_volley.png) |
| `gob_stab` | 0.38 / 0.10 / 0.40 | có | có | cận chiến | ![gob_stab_windup](art_ref/enemy_goblin_archer/gob_stab_windup.png) | ![gob_stab](art_ref/enemy_goblin_archer/gob_stab.png) |

### Goblin Pháp Sư (`art/sprites/goblin_mage/`)

Tổng quan: ![goblin_mage](art_ref/enemy_goblin_mage.png)

| Trạng thái | Minh họa |
|---|---|
| `idle.png` | ![idle](art_ref/enemy_goblin_mage/idle.png) |
| `hurt.png` | ![hurt](art_ref/enemy_goblin_mage/hurt.png) |
| `stunned.png` | ![stunned](art_ref/enemy_goblin_mage/stunned.png) |
| `dead.png` | ![dead](art_ref/enemy_goblin_mage/dead.png) |

| Đòn (id) | Báo trước / ra đòn / thu (giây) | Parry | Đỡ | Kiểu | Báo trước | Ra đòn |
|---|---|---|---|---|---|---|
| `gob_arcane_bolt` | 0.85 / 0.10 / 0.50 | không | có | bắn `arcane_orb` | ![gob_arcane_bolt_windup](art_ref/enemy_goblin_mage/gob_arcane_bolt_windup.png) | ![gob_arcane_bolt](art_ref/enemy_goblin_mage/gob_arcane_bolt.png) |
| `gob_mend` | 1.10 / 0.10 / 0.50 | có | có | hồi máu | ![gob_mend_windup](art_ref/enemy_goblin_mage/gob_mend_windup.png) | ![gob_mend](art_ref/enemy_goblin_mage/gob_mend.png) |
| `gob_arcane_burst` | 1.00 / 0.10 / 0.60 | không | có | bắn `arcane_orb`, từ độ khó Khó | ![gob_arcane_burst_windup](art_ref/enemy_goblin_mage/gob_arcane_burst_windup.png) | ![gob_arcane_burst](art_ref/enemy_goblin_mage/gob_arcane_burst.png) |
| `gob_zap` | 0.45 / 0.10 / 0.50 | có | có | cận chiến | ![gob_zap_windup](art_ref/enemy_goblin_mage/gob_zap_windup.png) | ![gob_zap](art_ref/enemy_goblin_mage/gob_zap.png) |

### Vua Thằn Lằn (`art/sprites/lizard_king/`) — BOSS

Tổng quan: ![lizard_king](art_ref/enemy_lizard_king.png)

| Trạng thái | Minh họa |
|---|---|
| `idle.png` | ![idle](art_ref/enemy_lizard_king/idle.png) |
| `hurt.png` | ![hurt](art_ref/enemy_lizard_king/hurt.png) |
| `stunned.png` | ![stunned](art_ref/enemy_lizard_king/stunned.png) |
| `dead.png` | ![dead](art_ref/enemy_lizard_king/dead.png) |

| Đòn (id) | Báo trước / ra đòn / thu (giây) | Parry | Đỡ | Kiểu | Báo trước | Ra đòn |
|---|---|---|---|---|---|---|
| `claw_swipe` | 0.42 / 0.12 / 0.35 | có | có | cận chiến | ![claw_swipe_windup](art_ref/enemy_lizard_king/claw_swipe_windup.png) | ![claw_swipe](art_ref/enemy_lizard_king/claw_swipe.png) |
| `tail_sweep` | 0.60 / 0.15 / 0.50 | không | có | cận chiến | ![tail_sweep_windup](art_ref/enemy_lizard_king/tail_sweep_windup.png) | ![tail_sweep](art_ref/enemy_lizard_king/tail_sweep.png) |
| `venom_lunge` | 0.55 / 0.35 / 0.55 | có | có | lao tới | ![venom_lunge_windup](art_ref/enemy_lizard_king/venom_lunge_windup.png) | ![venom_lunge](art_ref/enemy_lizard_king/venom_lunge.png) |
| `acid_spit` | 0.70 / 0.10 / 0.50 | không | có | bắn `acid_glob` | ![acid_spit_windup](art_ref/enemy_lizard_king/acid_spit_windup.png) | ![acid_spit](art_ref/enemy_lizard_king/acid_spit.png) |
| `leap_crush` | 0.60 / 1.40 / 0.90 | không | có | nhảy đè, bắn `shockwave`, từ độ khó Thường | ![leap_crush_windup](art_ref/enemy_lizard_king/leap_crush_windup.png) | ![leap_crush](art_ref/enemy_lizard_king/leap_crush.png) |
| `venom_rain` | 0.90 / 0.10 / 0.60 | không | có | bắn `acid_glob`, mưa từ trên đầu người chơi, chỉ khi cuồng nộ, từ độ khó Thường | ![venom_rain_windup](art_ref/enemy_lizard_king/venom_rain_windup.png) | ![venom_rain](art_ref/enemy_lizard_king/venom_rain.png) |
| `acid_volley` | 0.85 / 0.10 / 0.60 | không | có | bắn `acid_glob`, từ độ khó Khó | ![acid_volley_windup](art_ref/enemy_lizard_king/acid_volley_windup.png) | ![acid_volley](art_ref/enemy_lizard_king/acid_volley.png) |
| `summon_brood` | 0.90 / 0.10 / 0.60 | có | có | triệu hồi, chỉ khi cuồng nộ, từ độ khó Khó | ![summon_brood_windup](art_ref/enemy_lizard_king/summon_brood_windup.png) | ![summon_brood](art_ref/enemy_lizard_king/summon_brood.png) |
| `venom_storm` | 1.00 / 0.10 / 0.60 | không | có | bắn `acid_glob`, mưa từ trên đầu người chơi, từ độ khó Địa ngục | ![venom_storm_windup](art_ref/enemy_lizard_king/venom_storm_windup.png) | ![venom_storm](art_ref/enemy_lizard_king/venom_storm.png) |
| `shed_skin` | 1.50 / 0.10 / 0.60 | có | có | hồi máu, từ độ khó Địa ngục | ![shed_skin_windup](art_ref/enemy_lizard_king/shed_skin_windup.png) | ![shed_skin](art_ref/enemy_lizard_king/shed_skin.png) |
| `rage_roar` | 0.50 / 0.10 / 0.70 | không | có | bắn `shockwave`, gầm khi sang giai đoạn 2 | ![rage_roar_windup](art_ref/enemy_lizard_king/rage_roar_windup.png) | ![rage_roar](art_ref/enemy_lizard_king/rage_roar.png) |

### Thằn Lằn Con (`art/sprites/lizard_hatchling/`)

Tổng quan: ![lizard_hatchling](art_ref/enemy_lizard_hatchling.png)

| Trạng thái | Minh họa |
|---|---|
| `idle.png` | ![idle](art_ref/enemy_lizard_hatchling/idle.png) |
| `hurt.png` | ![hurt](art_ref/enemy_lizard_hatchling/hurt.png) |
| `stunned.png` | ![stunned](art_ref/enemy_lizard_hatchling/stunned.png) |
| `dead.png` | ![dead](art_ref/enemy_lizard_hatchling/dead.png) |

| Đòn (id) | Báo trước / ra đòn / thu (giây) | Parry | Đỡ | Kiểu | Báo trước | Ra đòn |
|---|---|---|---|---|---|---|
| `hatch_bite` | 0.35 / 0.10 / 0.40 | có | có | cận chiến | ![hatch_bite_windup](art_ref/enemy_lizard_hatchling/hatch_bite_windup.png) | ![hatch_bite](art_ref/enemy_lizard_hatchling/hatch_bite.png) |
| `hatch_pounce` | 0.45 / 0.25 / 0.45 | có | có | lao tới | ![hatch_pounce_windup](art_ref/enemy_lizard_hatchling/hatch_pounce_windup.png) | ![hatch_pounce](art_ref/enemy_lizard_hatchling/hatch_pounce.png) |

## 5. Đạn (`art/sprites/projectiles/<tên>/fly.png`)

| Tên | Dùng cho | Minh họa |
|---|---|---|
| `arrow` | tên của người chơi (cung) | ![arrow](art_ref/projectile/arrow.png) |
| `poison_arrow` | tên tẩm độc (bẫy Tầng 2) | ![poison_arrow](art_ref/projectile/poison_arrow.png) |
| `magic_bolt` | phép của gậy | ![magic_bolt](art_ref/projectile/magic_bolt.png) |
| `goblin_arrow` | tên Goblin cung thủ | ![goblin_arrow](art_ref/projectile/goblin_arrow.png) |
| `arcane_orb` | cầu phép Goblin pháp sư | ![arcane_orb](art_ref/projectile/arcane_orb.png) |
| `acid_glob` | axit / mưa độc của Vua Thằn Lằn | ![acid_glob](art_ref/projectile/acid_glob.png) |
| `shockwave` | sóng chấn động chạy trên mặt đất (Ogre, Vua Thằn Lằn) | ![shockwave](art_ref/projectile/shockwave.png) |

Tên bẫy ở Tầng 1 dùng `arrow`. Vẽ hướng bay **sang phải**, lặp (2–4 khung).

## 6. Vật thể trong màn (chưa có chỗ gắn hình)

Các vật dưới đây hiện vẽ bằng code. Khi bạn có hình, báo tôi để gắn (giống cách gắn nhân vật):

| Vật | Gợi ý | Minh họa |
|---|---|---|
| campfire | lửa trại, lửa lặp 4–6 khung | ![campfire](art_ref/object/campfire.png) |
| chest | rương đóng | ![chest](art_ref/object/chest.png) |
| chest_open | rương mở | ![chest_open](art_ref/object/chest_open.png) |
| exit_portal | cổng ra (Tầng 1–2), lặp | ![exit_portal](art_ref/object/exit_portal.png) |
| spikes | gai (tile 8 px lặp ngang) | ![spikes](art_ref/object/spikes.png) |
| training_dummy | hình nộm phòng tập | ![training_dummy](art_ref/object/training_dummy.png) |

## 7. Icon đồ (`art/icons/items/<id>.png`, 16×16 hoặc 32×32)

| id | Tên | Loại |
|---|---|---|
| `longsword` | Kiếm dài | Vũ khí |
| `sword_shield` | Kiếm và khiên | Vũ khí |
| `spear` | Giáo | Vũ khí |
| `hammer` | Búa | Vũ khí |
| `bow` | Cung | Vũ khí |
| `staff` | Gậy | Vũ khí |
| `great_shield` | Khiên lớn | Vũ khí |
| `gauntlet` | Găng tay | Vũ khí |
| `thunder_maul` | Búa Sấm Truyền | Vũ khí · Anh Hùng |
| `blood_reaper` | Lưỡi Hái Máu | Vũ khí · Anh Hùng |
| `gale_bow` | Cung Cuồng Phong | Vũ khí · Anh Hùng |
| `fate_staff` | Gậy Thiên Mệnh | Vũ khí · Anh Hùng |
| `leather_cap` | Mũ Da | Mũ |
| `mage_hood` | Mũ Trùm Pháp Sư | Mũ |
| `iron_helm` | Mũ Sắt | Mũ |
| `cloth_tunic` | Áo Vải | Giáp |
| `ranger_vest` | Áo Thợ Săn | Giáp |
| `chainmail` | Giáp Xích | Giáp |
| `leather_pants` | Quần Da | Quần |
| `plated_greaves` | Quần Giáp | Quần |
| `worn_boots` | Giày Cũ | Giày |
| `swift_boots` | Giày Gió | Giày |
| `copper_ring` | Nhẫn Đồng | Phụ kiện |
| `power_band` | Vòng Sức Mạnh | Phụ kiện |
| `vigor_amulet` | Bùa Sinh Lực | Phụ kiện |
| `focus_pendant` | Mặt Dây Tập Trung | Phụ kiện |
| `lucky_charm` | Bùa May Mắn | Phụ kiện |
| `hp_potion` | Bình Máu | Tiêu hao |
| `mana_potion` | Bình Mana | Tiêu hao |

Icon thần (cho màn chọn buff) — chưa có chỗ gắn, báo tôi khi có: `war` (Thần Chiến Tranh), `wind` (Thần Gió), `wisdom` (Thần Tri Thức), `earth` (Thần Đất), `fate` (Thần Vận Mệnh), `blood` (Huyết Thần), `chaos` (Thần Hỗn Mang), `death` (Thần Chết), `greed` (Thần Tham Lam), `shadow` (Thần Bóng Tối).

## 8. Đã có sẵn bằng hình vẽ code (không bắt buộc vẽ lại)

Menu chính, màn chọn/tạo nhân vật, HUD, nền lâu đài: sinh bởi `tools/gen_menu_art.py`, `tools/gen_ui_art.py`, `tools/gen_ingame_art.py`. Muốn thay bằng hình vẽ tay thì lưu đè đúng tên và kích thước file trong `ui/main_menu/art/`, `ui/common/art/`, `ui/hud/art/`, `floors/base/art/`.
