# Tower of the Gods

Game leo tháp 2D làm bằng Godot 4.7.2. Thiết kế chi tiết: [PLAN.md](PLAN.md).

## Mở project
Mở Godot → Import → chọn `project.godot` trong thư mục này.

## Chơi
Menu chính → **Chơi** → chọn 1 trong 3 ô → tạo nhân vật (tên + độ khó → thuộc tính chính →
quay chỉ số, lưu ngay, không quay lại được → chọn vũ khí Rác) → vào Tầng 1.
Mỗi tầng: campfire (E) → đi sang phải để bắt đầu (cổng đóng lại) → hoàn thành mục tiêu →
đánh giá % → ≥60% chọn buff của thần, <60% nhận 1 điểm chỉ số → lên tầng.
Tầng 1 (Mưa Tên), Tầng 2 (Lối Đi Tẩm Độc) và Tầng 3 (Ogre) đã hoàn chỉnh; Tầng 4–5 vẫn là **tầng tạm** (giai đoạn 7–8).
**Tab** xem chỉ số · **U/I/O/P** dùng skill · **Esc** tạm dừng.

## Phòng tập
Menu chính → **Phòng tập** (không cần nhân vật): thử di chuyển, nhảy 2 lần, cúi, lướt 8 hướng, đánh combo,
parry (K) và đỡ đòn (L, cần Kiếm và khiên hoặc Khiên lớn) với hình nộm. Cuối phòng có giá 8 vũ khí (bấm E để thử).

## Chạy test (headless)
```bash
flatpak run org.godotengine.Godot --headless --path . res://tests/test_runner.tscn
```
Chỉ chạy một nhóm test (tên hàm chứa chuỗi): thêm `-- --only=goblin`.

Kiểm tra bàn phím thật (Linux, có cửa sổ): `tests/repro_new_run.tscn` tạo nhân vật qua giao diện, rồi
`tools/xkeys.py` gửi phím thật qua XTest (đi qua ibus như bàn phím thật) để xem nhân vật có đi được không:
```bash
flatpak run org.godotengine.Godot --path . res://tests/repro_new_run.tscn & python3 tools/xkeys.py
```

**Ô nhập tên** dùng `ui/common/text_input.gd` + gõ Telex tự làm (`ui/common/telex.gd`), không dùng LineEdit:
LineEdit bật bộ gõ hệ điều hành (ibus/Unikey), và trên Linux sau đó bộ gõ nuốt hết phím trong game.

## Cấu trúc
- `autoload/` — singleton: EventBus, Settings, InputManager, GameState
- `core/components/` — thành phần dùng chung: Health, Stamina, Mana, Stats, StatusEffect, Hitbox, Hurtbox
- `core/state_machine/` — StateMachine + State dùng cho player, quái, boss
- `core/resources/` — kiểu dữ liệu: StatModifier, StatusEffectData, DifficultyData
- `entities/player/` — nhân vật chính; mỗi trạng thái là 1 file trong `states/`
- `systems/combat/combat_formulas.gd` — công thức stamina STR/AGI, kết quả parry
- `floors/base/terrain_block.gd` — khối địa hình tạm (đặt `size` trong inspector)
- `systems/character/` — tính chỉ số từ thuộc tính, quay chỉ số khởi đầu, dữ liệu lưu nhân vật
- `floors/base/` — `base_floor.tscn` (tầng cha: campfire, cổng, mục tiêu, đánh giá) + `objectives/`
- `systems/skills/`, `systems/buffs/`, `systems/rewards/` — skill, hiệu ứng buff đặc biệt, bốc buff
- `entities/enemies/base/` — khung quái dùng chung (Enemy + AI đứng/đuổi/đánh/choáng/chết); mỗi đòn đánh là 1 file `EnemyAttackData` trong `data/enemies/`
- `entities/hazards/` — bộ bắn tên (ProjectileSpawner), gai, hố rơi, bục di chuyển — dùng lại cho mọi tầng
- `tools/gen_floors.py` — sinh scene Tầng 1–5 từ bảng (vị trí khối, gai, hố, bộ bắn tên, quái, đợt quái)
- `tools/gen_enemies.py` — sinh quái từ bảng: Goblin (Tầng 4), Vua Thằn Lằn + thằn lằn con (Tầng 5) — chỉ số, đòn đánh, scene. Đòn có thể: mưa đạn trên đầu người chơi (`spawn_at_target`), triệu hồi (`summon_scene`), hồi máu (`heal_allies`); `rage_attack` = đòn bắt buộc khi sang giai đoạn 2
- `floors/base/objectives/wave_objective.gd` — mục tiêu "sống sót qua các đợt quái": mỗi đợt là `WaveData`
  gồm nhiều `WaveEntry` (loại quái, số lượng ở độ khó Thường, bên trái/phải/cả hai, độ khó tối thiểu);
  số lượng tự nhân theo `spawn_count_mult` của độ khó
- `tools/gen_content.py` — sinh file thần / buff / skill (sửa bảng trong file rồi chạy lại)
- **Đồ đạc** (giai đoạn 9): `tools/gen_items.py` sinh độ hiếm (`data/rarity/`), mũ/giáp/quần/giày/phụ kiện
  (`data/items/`), dòng chỉ số ngẫu nhiên (`data/affixes/`), bình máu/mana (`data/consumables/`) và vũ khí
  Anh Hùng (`data/hero_weapons/`, điều kiện dùng = `HeroCondition`). File đồ là *mẫu*; đồ người chơi sở hữu
  là `ItemInstance` (mẫu + độ hiếm + level + dòng ngẫu nhiên). `systems/items/loot.gd` bốc đồ (LUCK + độ khó
  tăng đồ hiếm), `shop.gd` là thương nhân, `entities/interactables/chest/` là rương.
- **Cấp nhân vật**: EXP từ quái (`EnemyStats.exp`) và qua tầng (`FloorData.exp_reward` × điểm đánh giá),
  nhân `DifficultyData.exp_mult`. EXP cần: `CharacterData.exp_to_next()` (50, 81, 114, 149...). Mỗi cấp:
  +1 điểm, +5 máu, +3 thể lực, hồi đầy. Đồ cần cấp nhân vật ≥ level đồ.
- **Menu chính**: hình pixel art vẽ bằng `tools/gen_menu_art.py` (Python + Pillow) theo mẫu thiết kế: nền trời,
  đảo bay, tháp, mây, tàn tích + nhân vật (nhiều lớp để mây trôi), tiêu đề vàng `title_vi/en.png`, khung nút và
  icon → `ui/main_menu/art/`. Sửa script rồi chạy lại để vẽ lại. Font nút: Noto Serif Bold (`assets/fonts/`, giấy phép SIL OFL).
- **Giao diện menu dùng chung**: `ui/common/menu_theme.gd` (nền tháp, tiêu đề vàng có hoa văn, khung panel, nút phát
  sáng, nút chọn, thẻ vũ khí); hình khung/icon vẽ bằng `tools/gen_ui_art.py` → `ui/common/art/`. Màn chọn nhân vật và
  tạo nhân vật dùng bộ này; màn mới chỉ cần gọi `MenuTheme.*`.
- **Hình của bạn**: đặt sprite/icon vào `art/` là game tự dùng (`entities/common/sprite_animator.gd`), thiếu thì dùng
  hình tạm. Danh sách đầy đủ mọi animation / kỹ năng / quái / icon kèm ảnh minh họa: `docs/ART_GUIDE.md`
  (tạo lại bằng `tests/art_reference.tscn` + `tools/gen_art_guide.py`).
- **Hình từ ảnh tổng hợp**: `tools/extract_sheet_art.py` cắt nhân vật/quái/hiệu ứng/vật thể từ `art/source/art_sheet_v1.webp`
  (xóa nền, chia khung, thu nhỏ về cỡ game) → `art/sprites/`. Có sprite sheet chuẩn thì đặt đè lên file tương ứng.
- **HUD + nền lâu đài trong màn chơi**: `tools/gen_ingame_art.py` → `ui/hud/art/`, `floors/base/art/hall.png`.
- **Âm thanh**: `tools/gen_audio.py` tự tổng hợp 25 hiệu ứng (`audio/sfx/`) và 4 bản nhạc 8-bit (`audio/music/`,
  menu / lửa trại / đánh thường / boss), không dùng file tải về. `autoload/audio_manager.gd` phát âm thanh, phần lớn
  qua tín hiệu EventBus; âm lượng Nhạc / Hiệu ứng chỉnh ở Cài đặt và menu tạm dừng.
- **Cân bằng**: `tests/balance_report.tscn` in bảng số đòn cần để hạ từng quái và số đòn người chơi chịu được,
  theo từng độ khó: `flatpak run org.godotengine.Godot --headless --path . res://tests/balance_report.tscn`
- `data/` — nội dung game dạng `.tres` (sửa số liệu ở đây, không cần sửa code)
- `localization/translations.csv` — chữ hiển thị Tiếng Việt / Tiếng Anh

## Xuất bản Windows
Cần Export Templates 4.7.2 (Godot: Editor → Manage Export Templates). Rồi:
```bash
flatpak run org.godotengine.Godot --headless --path . --export-release "Windows Desktop" build/windows/TowerOfTheGods.exe
```
Ra 1 file `.exe` (dữ liệu nhúng sẵn), chép sang máy Windows là chạy.

## Thêm tầng mới
1. Tạo scene kế thừa `floors/base/base_floor.tscn` (Godot: Scene → New Inherited Scene), thêm địa hình
   vào `World`, quái vào `Enemies`, mục tiêu vào `Objectives`, đặt `room_size`.
2. Tạo `data/floors/floor_NNN.tres` (FloorData): số tầng, tên, `scene_path`, luật đánh giá.
