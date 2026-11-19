# Tower of the Gods

Game leo tháp 2D làm bằng Godot 4.7.2. Thiết kế chi tiết: [PLAN.md](PLAN.md).

## Mở project
Mở Godot → Import → chọn `project.godot` trong thư mục này.

## Chạy test (headless)
```bash
flatpak run org.godotengine.Godot --headless --path . res://tests/test_runner.tscn
```

## Cấu trúc
- `autoload/` — singleton: EventBus, Settings, InputManager, GameState
- `core/components/` — thành phần dùng chung: Health, Stamina, Mana, Stats, StatusEffect, Hitbox, Hurtbox
- `core/state_machine/` — StateMachine + State dùng cho player, quái, boss
- `core/resources/` — kiểu dữ liệu: StatModifier, StatusEffectData, DifficultyData
- `data/` — nội dung game dạng `.tres` (sửa số liệu ở đây, không cần sửa code)
- `localization/translations.csv` — chữ hiển thị Tiếng Việt / Tiếng Anh
