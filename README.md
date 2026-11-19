# Tower of the Gods

Game leo tháp 2D làm bằng Godot 4.7.2. Thiết kế chi tiết: [PLAN.md](PLAN.md).

## Mở project
Mở Godot → Import → chọn `project.godot` trong thư mục này.

## Chơi
Menu chính → **Chơi** → chọn 1 trong 3 ô → tạo nhân vật (tên + độ khó → thuộc tính chính →
quay chỉ số, lưu ngay, không quay lại được → chọn vũ khí Rác). Hiện tại vào game sẽ tới Phòng tập;
các tầng thật đến ở giai đoạn 4–5. **Tab** xem bảng chỉ số.

## Phòng tập
Menu chính → **Phòng tập** (không cần nhân vật): thử di chuyển, nhảy 2 lần, cúi, lướt 8 hướng, đánh combo,
parry (K) và đỡ đòn (L, cần Kiếm và khiên hoặc Khiên lớn) với hình nộm. Cuối phòng có giá 8 vũ khí (bấm E để thử).

## Chạy test (headless)
```bash
flatpak run org.godotengine.Godot --headless --path . res://tests/test_runner.tscn
```

## Cấu trúc
- `autoload/` — singleton: EventBus, Settings, InputManager, GameState
- `core/components/` — thành phần dùng chung: Health, Stamina, Mana, Stats, StatusEffect, Hitbox, Hurtbox
- `core/state_machine/` — StateMachine + State dùng cho player, quái, boss
- `core/resources/` — kiểu dữ liệu: StatModifier, StatusEffectData, DifficultyData
- `entities/player/` — nhân vật chính; mỗi trạng thái là 1 file trong `states/`
- `systems/combat/combat_formulas.gd` — công thức stamina STR/AGI, kết quả parry
- `floors/base/terrain_block.gd` — khối địa hình tạm (đặt `size` trong inspector)
- `systems/character/` — tính chỉ số từ thuộc tính, quay chỉ số khởi đầu, dữ liệu lưu nhân vật
- `data/` — nội dung game dạng `.tres` (sửa số liệu ở đây, không cần sửa code)
- `localization/translations.csv` — chữ hiển thị Tiếng Việt / Tiếng Anh
