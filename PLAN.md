# KẾ HOẠCH THIẾT KẾ — GAME LEO THÁP 2D (Godot 4.7.2) — v3

> Tên tạm: **Tower of the Gods** (đổi sau nếu muốn)
> Engine: Godot 4.7.2 (Flatpak trên Linux) — ngôn ngữ: **GDScript** — xuất bản: **PC Windows** (bàn phím + chuột + gamepad)
> Phạm vi giai đoạn này: hệ thống lõi + **5 tầng tutorial**, kiến trúc sẵn sàng mở rộng tới 100 tầng.
> Quản lý phiên bản: **Git**

**v3** đã gộp toàn bộ câu trả lời của bạn. Các mục **💡** là đề xuất của tôi. Các điểm tôi tự chọn khi bạn chưa trả lời nằm ở **mục 15**.

---

## 1. Vòng lặp chơi (Game Loop)

```
Menu chính
  → Chọn / tạo nhân vật (3 slot)
      Tạo mới: chọn độ khó → chọn thuộc tính chính → quay chỉ số (không quay lại được)
               → chọn 1 vũ khí "Rác" ban đầu
  → [Vòng lặp mỗi tầng]
       Campfire (hồi đầy máu + mana, cộng điểm, xem/gán skill, trang bị, cửa hàng, lưu)
         → Vào thử thách → Hoàn thành
         → Màn hình đánh giá (%)
              ≥ 60%  → Chọn 1 trong 3 buff của các vị thần
              < 60%  → +1 điểm nâng cấp chỉ số
         → Lên tầng tiếp theo
  → Chết:
       - Chưa mở Save Point → chơi lại từ tầng 1 với chỉ số khởi đầu (đã quay lúc tạo nhân vật)
       - Đã mở Save Point (tầng 30, 60, 90) → về Save Point gần nhất,
         nhân vật trở về đúng trạng thái LÚC LẦN ĐẦU tới Save Point đó
         (mọi điểm, skill, buff nhận sau đó bị mất);
         đồ và tiền mất theo độ khó (xem mục 8.1)
```

### 1.1 Quy tắc nhân vật & độ khó
- Độ khó chọn **khi tạo nhân vật**, áp dụng cho toàn bộ tháp, **không đổi được**.
- Muốn đổi độ khó → **xóa nhân vật**, tạo mới, chơi lại từ đầu.
- "Lưu game" ở campfire chỉ để thoát game rồi chơi tiếp, không dùng để quay lại khi chết.
- **Save Point**: lần đầu chạm vào sẽ chụp lại (snapshot) toàn bộ trạng thái nhân vật; snapshot này **không bị ghi đè** khi quay lại sau.

---

## 2. Kiến trúc tổng thể (ưu tiên tái sử dụng)

Nguyên tắc:
1. **Dữ liệu tách khỏi code**: mọi thứ thêm mới được (tầng, thần, buff, skill, vũ khí, vật phẩm, quái, độ khó, độ hiếm) là file **Resource `.tres`**. Thêm nội dung = thêm file, **không sửa code lõi**.
2. **Component thay vì kế thừa sâu**: Player và quái dùng chung `HealthComponent`, `StaminaComponent`, `HitboxComponent`, `HurtboxComponent`, `StatsComponent`, `StatusEffectComponent`...
3. **Giao tiếp qua Signal / EventBus**.
4. **State Machine** dùng chung cho Player, quái, boss.
5. **Đa ngôn ngữ**: mọi chữ hiển thị đi qua file dịch (`translations.csv`) — Tiếng Việt + Tiếng Anh.

### 2.1 Autoload (Singleton)
| Tên | Vai trò |
|---|---|
| `GameState` | Nhân vật đang chơi: tầng, độ khó, thuộc tính, chỉ số, buff, skill, trang bị, túi đồ, tiền |
| `EventBus` | Signal toàn cục: `floor_completed`, `player_died`, `buff_chosen`, `stat_changed`, `item_looted`... |
| `FloorRegistry` | Tự quét `data/floors/` → danh sách tầng theo số |
| `SaveManager` | Lưu/tải 3 slot, snapshot Save Point, xóa nhân vật |
| `LootManager` | Rơi đồ / mở rương theo độ hiếm + LUCK + độ khó |
| `AudioManager` | Nhạc, hiệu ứng âm thanh |

### 2.2 Cấu trúc thư mục
```
res://
├── autoload/
├── core/
│   ├── components/      # Health, Stamina, Hitbox, Hurtbox, Stats, StatusEffect...
│   ├── state_machine/
│   └── utils/
├── data/                # *** Toàn bộ nội dung game dạng Resource ***
│   ├── difficulty/      # easy / normal / hard / hell
│   ├── attributes/      # str / agi / int / luck
│   ├── stat_roll/       # bảng tỉ lệ quay chỉ số khởi đầu
│   ├── gods/            # 10 vị thần (5 chính thần + 5 tà thần)
│   ├── buffs/
│   ├── skills/          # skill từ thần + skill rèn luyện
│   ├── training/        # các mốc mở skill rèn luyện
│   ├── rarity/          # rác / thường / hiếm / độc nhất / thần thánh
│   ├── weapons/         # 8 loại vũ khí + vũ khí Anh Hùng
│   ├── items/           # mũ, giáp, quần, giày, phụ kiện, tiêu hao
│   ├── loot_tables/
│   ├── shops/
│   ├── enemies/
│   └── floors/          # floor_001.tres ... floor_005.tres
├── entities/
│   ├── player/
│   ├── enemies/         # ogre, goblin_warrior, goblin_mage, goblin_archer, lizard_boss
│   ├── projectiles/     # arrow, poison_arrow, fireball, acid...
│   └── interactables/   # campfire, chest, door, save_point, merchant
├── floors/
│   ├── base/            # BaseFloor.tscn + các FloorObjective
│   └── floor_001/ ... floor_005/
├── systems/             # rating, buff_offer, difficulty_scaler, spawner, inventory...
├── ui/                  # HUD, campfire, chọn buff, đánh giá, túi đồ, cửa hàng, menu
├── localization/        # translations.csv (vi, en)
└── assets/              # sprites, âm thanh, font
```

### 2.3 Resource cốt lõi (rút gọn)
```gdscript
class_name FloorData extends Resource
@export var floor_number: int
@export var display_name_key: String
@export var scene: PackedScene
@export var objectives: Array[FloorObjective]
@export var rating_rules: RatingRules
@export var buff_pool: Array[BuffData]      # rỗng = dùng pool chung
@export var has_campfire := true
@export var is_save_point := false          # true ở tầng 30/60/90

class_name DifficultyData extends Resource  # easy/normal/hard/hell
@export var enemy_hp_mult, enemy_damage_mult, enemy_speed_mult, enemy_armor_mult: float
@export var projectile_speed_mult, spawn_count_mult: float
@export var boss_skill_tier: int
@export var death_gold_loss: float          # % tiền mất khi chết (mục 8.1)
@export var death_item_loss: int            # NONE / BAG / BAG_AND_EQUIPPED

class_name GodData extends Resource
@export var id, name_key, icon
@export var alignment: int                  # CHÍNH THẦN / TÀ THẦN
@export var base_appear_weight: float
@export var luck_weight_bonus: float

class_name BuffData extends Resource
@export var god: GodData
@export var rarity: RarityData
@export var kind: int                       # PASSIVE / ACTIVE_SKILL / HERO_WEAPON
@export var benefits: Array[StatModifier]
@export var costs: Array[StatModifier]      # cái giá phải trả (tà thần)
@export var debuffs: Array[StatusEffectData]
@export var grants_skill: SkillData
@export var grants_weapon: WeaponData       # vũ khí Anh Hùng do thần ban

class_name WeaponData extends ItemData
@export var weapon_type: int                # LONGSWORD / SWORD_SHIELD / SPEAR / HAMMER / BOW / STAFF / GREAT_SHIELD / GAUNTLET
@export var level: int
@export var requirements: Array[Requirement] # VD: Búa lv20 → STR ≥ 15
@export var is_hero: bool                   # nhãn Anh Hùng
@export var hero_conditions: Array[Requirement] # trường hợp được phép dùng
@export var can_block: bool
@export var stamina_weight: float           # vũ khí nặng tốn stamina hơn
@export var attack_scene: PackedScene
```

**Thêm tầng 6** = tạo `floors/floor_006/` (kế thừa `BaseFloor`) + `data/floors/floor_006.tres`.
**Thêm thần / buff / vũ khí** = tạo file `.tres` mới trong thư mục tương ứng.

---

## 3. Nhân vật chính (Player)

### 3.1 Điều khiển (đổi được trong Settings, có sẵn sơ đồ gamepad)
| Hành động | Phím | Ghi chú |
|---|---|---|
| Trái / Phải | A / D | |
| Nhảy | W | **Nhảy 2 lần**; có coyote time + jump buffer |
| Cúi | S | Giảm hitbox, né đòn cao |
| Dash | Space | **8 hướng**; i-frame ngắn; dùng được trên không |
| Tấn công | J / chuột trái | Kiểu đòn tùy vũ khí |
| Parry | K | Không tốn stamina |
| Block | L / chuột phải (giữ) | Chỉ với vũ khí có khiên; tốn stamina |
| Skill 1–3 | U / I / O | |
| Skill cuối (Ultimate) | P | |
| Đổi vũ khí | Q | **Đổi bất kỳ lúc nào** (giữa 2 vũ khí gán sẵn) 💡 |
| Tương tác | E | Campfire, rương, cửa, thương nhân |
| Túi đồ | Tab | |

State machine: `Idle, Run, Jump, DoubleJump, Fall, Crouch, Dash, Attack, Parry, ParryWhiff, Block, Hurt, Stunned, Dead, CastSkill`.

### 3.2 Parry
- Bấm đúng thời điểm đòn địch chạm → không tốn stamina, không nhận sát thương.
- **Boss**: nhận sát thương phản đòn.
- **Quái thường**: máu < 50% → **kết liễu ngay**; máu ≥ 50% → **choáng + sát thương lớn**.
- **Parry trượt** (bấm sai lúc) → nhân vật **khựng ~0.3 giây**, dễ bị đánh trúng.
- Parry thành công được cộng vào điểm "Kỹ năng" khi đánh giá tầng.

### 3.3 Stamina
| Hành động | Tốn stamina |
|---|---|
| Block | Theo sát thương đỡ được; hết stamina → không đỡ được |
| Dash | Mức vừa phải; **giảm được qua skill/buff** |
| Tấn công | Ít hay nhiều tùy **cân bằng STR / AGI** (xem dưới) và độ nặng vũ khí |
| Parry | Không tốn |

**Cân bằng STR / AGI khi tấn công** (áp dụng cho mọi thuộc tính chính):
```
r = STR / (STR + AGI)                 # 0 = thuần AGI, 1 = thuần STR
stamina_cost = base_cost * weapon.stamina_weight * (0.6 + 0.8 * r)
damage_mult  = 0.85 + 0.30 * r
```
- STR cao, AGI thấp → mỗi đòn **tốn nhiều stamina hơn** nhưng **sát thương to hơn**.
- AGI cao, STR thấp → mỗi đòn **ít tốn stamina hơn** nhưng **sát thương thấp hơn**.
- Stamina tối đa và tốc độ hồi tăng theo **STR + AGI**.

---

## 4. Thuộc tính & chỉ số

### 4.1 Thuộc tính
| Thuộc tính | Luôn tăng | Tăng sát thương gốc |
|---|---|---|
| **STR** | Máu tối đa, hồi máu, stamina | Chỉ khi STR là thuộc tính chính |
| **AGI** | Tốc độ di chuyển, tốc độ đánh, stamina | Chỉ khi AGI là thuộc tính chính |
| **INT** | Mana tối đa, hồi mana | Chỉ khi INT là chính (tăng ít hơn) + **giảm hồi chiêu** (chỉ khi INT là chính) |
| **LUCK** | Tỉ lệ chí mạng, tỉ lệ gặp thần/buff mạnh (gồm Thần Vận Mệnh), chất lượng đồ khi mở rương | Không. Không cộng điểm thường được, chỉ tăng bằng cách đặc biệt (buff, vật phẩm, sự kiện) |

Công thức (số ví dụ, sẽ cân bằng sau, nằm trong `data/attributes/*.tres`):
```
max_hp        = 100 + STR * 10
hp_regen      = 0.5 + STR * 0.1 /giây
move_speed    = 200 + AGI * 3
attack_spd    = 1.0 + AGI * 0.02
max_stamina   = 100 + STR * 3 + AGI * 3
stamina_regen = 20 + AGI * 0.5 /giây
max_mana      = 50  + INT * 8
mana_regen    = 1.0 + INT * 0.15
base_damage   = 10 + (điểm thuộc tính chính) * hệ số (STR 2.0 / AGI 1.8 / INT 1.0)
cdr           = INT * 1% (tối đa 40%), chỉ khi INT là chính
crit_chance   = 5% + LUCK * 1%
```
Chỉ số cuối = **gốc + điểm cộng + modifier (buff, vũ khí, trang bị)**.

### 4.2 Quay chỉ số khởi đầu (không quay lại được)
| Tỉ lệ | Tổng điểm (STR+AGI+INT) | LUCK |
|---|---|---|
| 0.01% | 20 | 5 |
| 1% | 15 | 3 hoặc 4 |
| 5% | 13 | 1 → 3 |
| 15% | 10 | 1 hoặc 2 |
| Còn lại (78.99%) | 8 | 1 |

- Thuộc tính chính nhận **tối thiểu 40%** tổng điểm (làm tròn lên), phần còn lại chia **ngẫu nhiên** cho cả 3 thuộc tính.
- 💡 Hiệu ứng quay đẹp mắt, mức hiếm có màu riêng (vàng, cầu vồng...).

### 4.3 Skill rèn luyện
- Khi điểm của một thuộc tính đạt **mốc** (VD 10, 20, 35, 50...), người chơi **chọn 1 trong 3 skill rèn luyện** của thuộc tính đó.
- Mốc và danh sách skill nằm trong `data/training/`.

---

## 5. Vũ khí, trang bị, độ hiếm

### 5.1 Vũ khí khởi đầu (cấp "Rác"), chọn 1 khi tạo nhân vật
| Vũ khí | Kiểu chơi | Block | Độ nặng (stamina) |
|---|---|---|---|
| Kiếm dài | Chém tầm trung, cân bằng | ✗ | Vừa |
| Kiếm + khiên | Chém ngắn, đỡ đòn | ✓ | Vừa |
| Giáo | Đâm tầm xa, xuyên nhiều mục tiêu | ✗ | Vừa |
| Búa | Chậm, sát thương lớn, phá giáp, gây choáng | ✗ | Nặng |
| Cung | Bắn xa | ✗ | Nhẹ |
| Gậy | Bắn phép, tốn mana | ✗ | Nhẹ |
| Khiên lớn | Đỡ rất tốt, đập khiên, chậm | ✓ (tốn ít stamina hơn khi đỡ) | Nặng |
| Găng tay | Combo rất nhanh, tầm rất ngắn | ✗ | Rất nhẹ |

💡 Mỗi loại vũ khí có thuộc tính phù hợp (búa–STR, cung–AGI, gậy–INT) để thưởng thêm sát thương.

### 5.2 Cấp độ & yêu cầu vũ khí
- Mỗi vũ khí có **level** và **yêu cầu thuộc tính** tương ứng. VD: **Búa lv20 → cần STR ≥ 15**.
- Không đủ yêu cầu thì **không trang bị được**.

### 5.3 Độ hiếm
`Rác → Thường → Hiếm → Độc nhất → Thần thánh`, mỗi cấp có màu riêng và chỉ số cao dần.

**Anh Hùng** là **nhãn riêng**, không phải một cấp độ hiếm:
- Là vũ khí **do thần ban** (một loại phần thưởng khi chọn buff).
- Chỉ dùng được **trong một số trường hợp / điều kiện đặc biệt**, VD: chỉ khi đang đánh boss, khi máu < 30%, khi đã nhận đủ 3 buff của cùng một thần, khi thuộc tính chính là STR...
- Điều kiện nằm trong `hero_conditions` → thêm vũ khí Anh Hùng mới chỉ cần thêm dữ liệu.

### 5.4 Ô trang bị
**Vũ khí** (2 ô, đổi bất kỳ lúc nào), **Mũ**, **Giáp**, **Quần**, **Giày**, **4 Phụ kiện**.

### 5.5 Rương, tiền, cửa hàng
- **Rương**: đặt trong tầng (có thể giấu); LUCK nâng tỉ lệ ra cấp hiếm cao.
- **Tiền**: rơi từ quái, rương, thưởng hoàn thành tầng.
- **Cửa hàng**: thương nhân ở campfire.
- **Tiêu hao**: bình máu, bình mana.

---

## 6. Hệ thống tầng

### 6.1 `BaseFloor` (scene cha)
Gồm sẵn: điểm xuất hiện Player, Camera, HUD, khu **Campfire**, cổng bắt đầu thử thách, `FloorObjective`, `RatingTracker`, cổng lên tầng. Tầng 30/60/90 có thêm **Save Point**.

### 6.2 Mục tiêu tái sử dụng (`FloorObjective`)
| Loại | Dùng cho |
|---|---|
| `ReachExitObjective`: đi tới đích | Tầng 1, 2 |
| `KillTargetObjective`: giết mục tiêu chỉ định | Tầng 3, 5 |
| `KillAllWavesObjective`: giết hết các đợt | Tầng 4 |
| `SurviveObjective`: sống sót X giây | Dự phòng cho tầng sau |

### 6.3 `ProjectileSpawner` + `SpawnPattern`
Dùng chung cho tầng 1, 2 và quái bắn xa: hướng, góc, tần suất, tốc độ, loại đạn.

---

## 7. Thiết kế 5 tầng tutorial

| Tầng | Nội dung | Dạy người chơi | Thay đổi theo độ khó |
|---|---|---|---|
| **1** | Màn ngang: **đi từ điểm bắt đầu tới đích** trong khi mũi tên bay tới từ nhiều hướng. Tới đích mới qua tầng. | Di chuyển, nhảy 2 lần, cúi, dash | Tốc độ tên, mật độ tên, số hướng |
| **2** | Tên tẩm **độc** (sát thương theo thời gian) + địa hình: hố, bậc, bục di chuyển, gai. Tới đích. | Kết hợp nhảy + dash, platforming, quản lý stamina | Tốc độ tên, độ mạnh/thời lượng độc, tốc độ bục |
| **3** | **Ogre**: đập đất (sóng chấn động), vung chùy, lao tới; có báo hiệu trước đòn. | Tấn công, parry, block, đọc đòn | Máu, sát thương, tốc đánh, tốc chạy, giáp |
| **4** | Các toán **Goblin**: chiến binh (cận chiến), cung thủ (bắn xa), pháp sư (phép + hồi máu đồng đội). 2–3 đợt. | Ưu tiên mục tiêu, đánh đám đông, dùng skill | Số lượng mỗi đợt, số đợt |
| **5** | **Boss Lizard** nhiều phase: quét đuôi, phun axit, nhảy đập, lao cát, triệu hồi thằn lằn con, cuồng nộ khi máu thấp. | Tổng hợp mọi kỹ năng | Chỉ số + **mở thêm chiêu** (Dễ 3 / Thường 4 / Khó 5 / Địa ngục 6 + phase 3) |

💡 Mỗi tầng 1–5 có **1 rương nhỏ** để giới thiệu hệ thống loot.

---

## 8. Độ khó

| | Dễ | Thường | Khó | Địa ngục |
|---|---|---|---|---|
| Máu quái | ×0.7 | ×1.0 | ×1.4 | ×2.0 |
| Sát thương quái | ×0.6 | ×1.0 | ×1.5 | ×2.2 |
| Tốc độ (quái/đạn) | ×0.8 | ×1.0 | ×1.2 | ×1.4 |
| Giáp | ×0.5 | ×1.0 | ×1.5 | ×2.0 |
| Số lượng quái | ×0.75 | ×1.0 | ×1.3 | ×1.6 |
| 💡 Tỉ lệ buff/đồ hiếm | ×1.0 | ×1.0 | ×1.15 | ×1.3 |

### 8.1 Mất đồ & tiền khi chết (về Save Point)
| Dễ | Thường | Khó | Địa ngục |
|---|---|---|---|
| Mất 10% tiền | Mất 30% tiền | Mất 60% tiền + đồ trong túi (giữ đồ đang mặc) | Mất hết tiền + đồ trong túi + đồ đang mặc (trở về đúng snapshot) |

(Số đề xuất, nằm trong `data/difficulty/*.tres`, bạn chỉnh tự do.)

---

## 9. Đánh giá tầng (Rating %)

| Tiêu chí | Trọng số |
|---|---|
| Máu còn lại / sát thương phải nhận | 40% |
| Thời gian hoàn thành (so với mốc chuẩn) | 30% |
| Kỹ năng (parry thành công, combo, không trúng độc...) | 30% |

- **≥ 60%** → chọn 1 trong 3 buff. **< 60%** → +1 điểm chỉ số.
- 💡 Hạng chữ: S (≥90) / A (≥75) / B (≥60) / C (≥40) / D.

---

## 10. Các vị thần & buff (10 thần)

Mỗi lần thưởng: bốc **3 lựa chọn**. Thần xuất hiện theo trọng số; **LUCK tăng tỉ lệ thần mạnh và Thần Vận Mệnh**. Mọi thần đều có buff **passive**, **skill chủ động**, và có thể ban **vũ khí Anh Hùng**. 💡 Trùng buff đã có → nâng cấp buff đó.

### 10.1 Chính thần (lợi ích thuần)
| Thần (tên tạm) | Chủ đề |
|---|---|
| Thần Chiến Tranh | Sát thương, chí mạng, hút máu |
| Thần Gió | Tốc độ, dash (giảm stamina dash), né tránh |
| Thần Tri Thức | Mana, skill, hồi chiêu |
| Thần Đất | Máu, giáp, block/parry, stamina |
| Thần Vận Mệnh | LUCK, buff ngẫu nhiên đặc biệt |

### 10.2 Tà thần (sức mạnh lớn, phải đánh đổi)
| Tà thần (tên tạm) | Chủ đề | Ví dụ buff |
|---|---|---|
| Huyết Thần | Đổi máu lấy sức mạnh | +50% sát thương, nhưng −30% máu tối đa |
| Thần Hỗn Mang | Ngẫu nhiên, khó đoán | Mỗi tầng ngẫu nhiên đổi chỗ 2 chỉ số; đòn đánh có % gây nổ |
| Thần Chết | Liều mạng, kết liễu | Máu < 30% → sát thương ×2; không hồi máu tự nhiên |
| Thần Tham Lam | Tiền, đồ, LUCK | +LUCK, rương xịn hơn, nhưng mất % tiền khi bị đánh trúng |
| Thần Bóng Tối | Hy sinh skill để mạnh lên | Phong ấn 1 ô skill → +40% tốc đánh và sát thương thường |

💡 Tà thần có màu tím đỏ; nhận buff tà thần sẽ có câu thoại cảnh báo.

---

## 11. Campfire (đầu mỗi tầng)

1. **Nghỉ ngơi**: hồi đầy máu và mana
2. **Nâng chỉ số**: tiêu điểm cho STR / AGI / INT
3. **Kỹ năng**: xem mọi skill/buff (nguồn: thần hoặc rèn luyện), gán vào U / I / O / P
4. **Túi đồ & trang bị**
5. **Thương nhân**
6. **Lưu game**
7. **Lên đường**

---

## 12. Đồ họa, âm thanh, UI

- Pixel-art, độ phân giải gốc **640×360**, scale lên 1920×1080.
- Dùng **asset miễn phí bản quyền CC0** (Kenney, itch.io, OpenGameArt). Tôi sẽ **đề xuất từng gói (tên, nguồn, dung lượng) và hỏi bạn trước khi tải**. Chỗ nào chưa có asset phù hợp sẽ dùng hình khối tạm; thay sprite sau không cần sửa code.
- UI **Tiếng Việt + Tiếng Anh**, đổi trong Settings. Font hỗ trợ đầy đủ dấu tiếng Việt.

---

## 13. Xuất bản Windows

- Dùng **Windows export template** của Godot 4.7.2 (tải từ trang chính thức Godot, tôi hỏi trước khi tải), xuất `.exe` ngay trên Linux.
- Hỗ trợ **bàn phím + chuột** và **gamepad**.

---

## 14. Lộ trình triển khai

| Giai đoạn | Nội dung | Kiểm tra được |
|---|---|---|
| **1. Nền móng** | Project, git, autoload, EventBus, component, state machine, input map (phím + gamepad), đa ngôn ngữ | Chạy được scene trống, đổi ngôn ngữ |
| **2. Player** | Di chuyển, nhảy 2 lần, cúi, dash 8 hướng, tấn công, parry (+ trượt), block, stamina | Điều khiển nhân vật trong phòng test |
| **3. Nhân vật & chỉ số** | Tạo nhân vật (độ khó, thuộc tính chính, quay chỉ số, chọn vũ khí), 8 vũ khí rác, 3 slot lưu/xóa | Tạo được nhân vật, thử 8 vũ khí |
| **4. Hệ thống lõi** | FloorData, BaseFloor, Campfire, Rating, 10 thần + buff, skill rèn luyện | Chơi được vòng lặp với 1 tầng giả |
| **5. Tầng 1–2** | ProjectileSpawner, tên thường/độc, địa hình | Chơi được tầng 1–2 |
| **6. Tầng 3** | Ogre + AI, parry kết liễu/choáng | Đánh được Ogre |
| **7. Tầng 4** | 3 loại Goblin + hệ thống đợt | Đánh được tầng 4 |
| **8. Tầng 5** | Boss Lizard nhiều phase | Đánh được boss |
| **9. Kinh tế** | Rương, tiền, túi đồ, 10 ô trang bị, độ hiếm, level/yêu cầu vũ khí, vũ khí Anh Hùng, cửa hàng, Save Point + mất đồ theo độ khó | Mở rương, mua bán, trang bị |
| **10. Hoàn thiện** | Asset, âm thanh, cân bằng, hướng dẫn, xuất bản Windows | Bản `.exe` chơi trọn 5 tầng |

Mỗi giai đoạn: chạy thử, commit Git, bạn kiểm tra trước khi đi tiếp.

---

## 15. Những điểm tôi tự chọn (bạn có thể sửa bất kỳ lúc nào)

| # | Điểm | Tôi chọn |
|---|---|---|
| 1 | Số slot nhân vật | 3 slot |
| 2 | Snapshot Save Point gồm gì | **Toàn bộ** nhân vật lúc lần đầu tới: chỉ số, skill, buff, trang bị |
| 3 | Đổi vũ khí bất kỳ lúc nào | 2 ô vũ khí, bấm **Q** để đổi |
| 4 | Mất đồ/tiền theo độ khó | Bảng ở mục 8.1 |
| 5 | Công thức stamina STR/AGI | Mục 3.3 |
