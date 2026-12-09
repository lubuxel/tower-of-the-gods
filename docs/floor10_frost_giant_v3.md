# Tầng 10 – Người Khổng Lồ Băng (bản v3: 2 thanh máu)

Tài liệu này mô tả boss tầng 10 sau khi làm lại thành **2 giai đoạn, 2 thanh máu**:
chỉ số, bộ chiêu, cách khắc chế, và **danh sách ảnh cần vẽ** (cái nào đã có ✅,
cái nào cần vẽ mới ⭐).

---

## 1. Tổng quan trận đánh

| | Thanh 1 – **Ngai Vàng** | (chuyển giai đoạn) | Thanh 2 – **Xuống Sàn** |
|---|---|---|---|
| Vị trí | Ngồi trên ngai, sát mép phải đại sảnh. **Không di chuyển.** | Sụp xuống ngai → ngai vỡ tung → bước xuống sàn | Đứng dưới sàn, **đi bộ** về phía người chơi, quay mặt theo người chơi |
| Kiểu đánh | Đánh từ xa: bàn tay băng, hơi thở, tảng băng, mưa băng, sóng băng, gọi sói | Không bị đánh trúng (3,4 giây). Thanh 2 đầy dần | Cận chiến với chùy: vung chùy, dậm chân, lao tới, hơi thở, ném tảng băng |
| Điểm yếu | Tim Băng mở khi **gục đầu** (choáng) | – | Tim Băng mở khi **quỳ** (choáng); từ **50% thanh 2** trời tối: tim **mở luôn** |
| Bối cảnh | Đại sảnh ban ngày | – | Đại sảnh ban ngày → **Đêm Vĩnh Cửu** khi thanh 2 < 50% (tối, bão tuyết, lò sưởi) |

Thanh máu trên HUD hiện tên kèm giai đoạn: *"Người Khổng Lồ Băng — Ngai Vàng (1/2)"* rồi
*"— Xuống Sàn (2/2)"*. Hết thanh 1 boss **không chết**. Chỉ hết thanh 2 mới chạy cảnh chết
(gục → tim vỡ → tan thành băng → trời sáng → bảng kết quả sau 4 giây).

---

## 2. Chỉ số

### Máu (nhân theo độ khó)

| | Dễ ×0,7 | Thường ×1 | Khó ×1,4 | Địa ngục ×2 |
|---|---|---|---|---|
| Thanh 1 – Ngai Vàng | 700 | 1000 | 1400 | 2000 |
| Thanh 2 – Xuống Sàn | 1120 | 1600 | 2240 | 3200 |
| Bàn tay băng (mỗi tay) | 49 | 70 | 98 | 140 |

### Sát thương và nhận sát thương

- **Sát thương gốc:** 16, nhân độ khó: Dễ ×0,6, Thường ×1, Khó ×1,5, Địa ngục ×2,2.
- **Tốc độ ra chiêu:** Dễ ×0,8, Thường ×1, Khó ×1,2, Địa ngục ×1,4.
- **Đánh vào thân:** chỉ ăn **12%** khi ngồi ngai, **15%** khi xuống sàn.
- **Tim Băng khi choáng:** ×2 sát thương, luôn chí mạng. Trong đêm tim mở thường trực: ×1.
- **Choáng (gục đầu / quỳ):** 4 giây. Khi choáng hai bàn tay được hồi lại.
- **Số lần parry chùy để boss quỳ:** Dễ 1, Thường 2, Khó 2, Địa ngục 3.
- **Thời gian nghỉ giữa 2 chiêu:** 1,6 / 1,3 / 1,1 / 0,9 giây.
- **Tốc độ đi bộ:** 34 px/giây. **Cú lao tới:** 330 px/giây.
- **Thưởng:** 160 vàng, 320 EXP (trước đây 120 vàng / 250 EXP).

---

## 3. Bộ chiêu

Thời gian ghi dạng **chuẩn bị → ra đòn → hồi**, tính bằng giây ở độ khó Thường.
Sát thương tính ở độ khó Thường.

### Thanh 1 – Ngai Vàng (ngồi yên)

| Chiêu | Thời gian | Sát thương | Cách né / khắc chế | Động tác dùng |
|---|---|---|---|---|
| **Bàn Tay Băng** | Bóng tay hiện dưới đất 0,9 → đập xuống → tay nằm lại 2 s | 20,8 | Tránh bóng. Khi tay nằm trên sàn: đánh vỡ tay → boss **gục đầu** | t_cast + bàn tay |
| **Hơi Thở Băng** | 1,0 → 1,2 (trúng mỗi 0,3 s) → 0,6 | 5,6 mỗi lần + Lạnh cóng | Núp sau chân cột (vùng trú) | t_roar |
| **Tảng Băng Triệu Hồi** | 0,7 → bay 1,1 s | 19,2 | **Parry đánh trả**: trả 2 tảng → boss **gục đầu** | t_cast |
| **Mưa Băng** | 0,6, 3 cột băng rơi quanh người chơi | 9,6 mỗi cột | Chạy khỏi bóng cột băng | t_roar |
| **Sóng Băng** *(mới)* | 0,8 → đập tay vịn → sóng chạy dọc sàn | 14,4 | Nhảy qua sóng | t_cast (nên có ⭐ t_armslam) |
| **Gọi Sói** | 1,0, khi thanh 1 < 75% | – | Dễ: không có. Thường: 1 bầy × 2. Khó: 2 × 2. Địa ngục: 2 × 3 | t_roar |
| **Ngục Băng** (chỉ Địa ngục) | Đóng băng người chơi 2,6 s (bấm liên tục để thoát), rồi bàn tay đập xuống | 25,6 | Bấm thoát nhanh | t_roar |

### Chuyển giai đoạn – Rời Ngai (3,4 giây, boss không bị đánh trúng)

| Thời điểm | Diễn biến |
|---|---|
| 0 – 1,5 s | Sụp xuống ngai (t_slump), tim chớp sáng. Gầm lên, thông báo *"Người khổng lồ đứng dậy rời ngai vàng!"* |
| 1,5 – 2,1 s | Người run lên trên ngai |
| 2,1 s | **Ngai vỡ tung** (đá băng văng, khói, rung màn hình). Boss xuất hiện đứng dưới sàn (x 712) và gầm |
| 2,1 – 3,4 s | Thanh 2 đầy dần, rồi trận đánh tiếp tục |

### Thanh 2 – Xuống Sàn (đi bộ, quay mặt theo người chơi)

| Chiêu | Thời gian | Sát thương | Cách né / khắc chế | Động tác dùng |
|---|---|---|---|---|
| **Vung Chùy** | 0,9 → 0,3 → 0,7, tầm 270 px | 22,4 | **Parry được**. Đủ số lần parry → boss **quỳ** | g_windup + a_club |
| **Dậm Chân** | 0,8 → 0,2 → 0,8, sóng chạy về hướng boss nhìn, 3 cột băng rơi | 14,4 sóng, 9,6 mỗi cột | Nhảy sóng, tránh cột băng | g_windup (nên có ⭐ g_stomp) |
| **Lao Tới** *(mới)* | 0,7 → lao 0,9 s → 0,8. Không parry được | 24 + hất văng | Nhảy qua hoặc lướt (i-frame) | g_windup / g_kneel tạm (cần ⭐ g_charge) |
| **Hơi Thở Băng** | như thanh 1, hướng theo mặt boss | 5,6 mỗi lần | Núp vùng trú | g_roar |
| **Ném Tảng Băng** | 0,7 → ném | 19,2 | Parry đánh trả 2 tảng → **quỳ** | g_windup (cần ⭐ g_throw) |

### Thanh 2 dưới 50% – Đêm Vĩnh Cửu

- Trời tối, có bão tuyết theo đợt, 2 lò sưởi. Tim **mở thường trực**.
- Hơi thở nhắm vào lò sưởi đang cháy: đứng trước lò và giữ đỡ để bảo vệ.
- Bộ chiêu: Vung Chùy, Hơi Thở, Mưa Băng, Dậm Chân, Lao Tới, Ngục Băng (Địa ngục).
- **Bão Cuối** khi thanh 2 < 15% (Địa ngục: thêm lần 2 dưới 7%):
  - Báo trước 5 / 4 / 3 giây theo độ khó; Dễ không có chiêu này.
  - Trúng mất **45% máu tối đa** và bị đóng băng.
  - Chỉ an toàn khi đứng cạnh lò sưởi đang cháy.

---

## 4. Danh sách ảnh

**Quy cách chung:**
- Nền trong suốt.
- **Mỗi hàng là 1 động tác**, các khung xếp trái → phải, khung trước cách khung sau một khoảng trống.
- Chân / đáy ngai **cùng một đường nền** ở mọi khung trong hàng.

Bộ hiện tại hơi nhỏ: mỗi khung chỉ khoảng 100 px. Nên vẽ to hơn, **mỗi khung khoảng 200–256 px**,
để lên game không bị mờ. Tên file như cột "Tên" thì mình cắt ảnh tự động bằng
`tools/extract_floor10_v2.py`.

**Hướng nhìn:**
- Boss **đứng**: vẽ **nhìn sang trái**. Game tự lật khi boss quay phải.
- Boss **ngồi ngai**: vẽ **nhìn thẳng** như bộ hiện tại.

### A. Ngồi ngai (thanh 1) – game vẽ cao khoảng 165 px

| Tên | Khung | Tốc độ | Nội dung | Trạng thái |
|---|---|---|---|---|
| t_idle | 14 | 8 fps, lặp | Ngồi thở, tim đập nhẹ | ✅ có (hàng 1) |
| t_roar | 14 | 12 fps | Há miệng gầm (thở băng, mưa băng, gọi sói). Khung 8–11 lặp khi giữ | ✅ có (hàng 2) |
| t_cast | 12 | 12 fps | Nghiêng tới, tim lóe (gọi tay, tảng băng) | ✅ có (hàng 3) |
| t_bow | 16 | 12 fps | Khung 0–7 gục đầu (giữ khung 7 khi choáng, tim lộ), 8–15 ngẩng lên | ✅ có (hàng 4) |
| t_slump | 18 | 12 fps | Hết thanh 1: sụp hẳn xuống ngai | ✅ có (hàng 5) |
| ⭐ t_armslam | 10–12 | 14 fps | Nhấc nắm đấm, **đập tay vịn** (cho Sóng Băng) | cần vẽ |
| ⭐ t_rise | 16–20 | 12 fps | Từ tư thế sụp → **đứng dậy, bước xuống khỏi ngai** (chân chạm sàn ở khung cuối, khớp tư thế g_roar khung 0) | cần vẽ |
| ⭐ t_throne_break | 12–16 | 14 fps | **Ngai trống** nứt rồi vỡ tung (vẽ riêng, không có boss) | cần vẽ |
| ⭐ t_hurt | 4–6 | 14 fps | Giật người khi trúng đòn mạnh | nên có |

> Có ⭐ t_rise và ⭐ t_throne_break thì cảnh chuyển giai đoạn liền mạch: boss đứng dậy
> và bước xuống, ngai vỡ phía sau. Hiện tại mình đang tạm che bằng hiệu ứng đá băng văng
> rồi boss hiện ra dưới sàn.

### B. Đứng dưới sàn (thanh 2) – game vẽ cao khoảng 135 px, nhìn sang trái

| Tên | Khung | Tốc độ | Nội dung | Trạng thái |
|---|---|---|---|---|
| g_idle | 15 | 8 fps, lặp | Đứng thở | ✅ có |
| g_roar | 15 | 12 fps | Gầm (hơi thở, đêm buông) | ✅ có |
| g_windup | 14 | 10–14 fps | Ngả người lấy đà (dùng chung cho chùy / dậm / ném) | ✅ có |
| g_kneel | 13 | 12 fps | Quỳ xuống (choáng) | ✅ có |
| g_death | 12 | 7 fps | Vỡ thành băng | ✅ có |
| a_club | 16 | – | Tay cầm chùy vẽ đè lên thân khi vung | ✅ có |
| ⭐ g_walk | 12–16 | 10 fps, lặp | **Đi bộ nặng nề** (hiện tại tạm dùng g_idle nhún người) | cần vẽ |
| ⭐ g_charge | 6 + 8 + 6 | 14 fps | **Lao tới**: 6 khung hạ vai lấy đà, 8 khung chạy lặp, 6 khung phanh / đâm tường | cần vẽ |
| ⭐ g_club | 16–20 | 16 fps | Vung chùy **liền thân** (thân + chùy một hình, đẹp hơn ghép a_club) | nên có |
| ⭐ g_stomp | 12 | 14 fps | Nhấc chân, dậm xuống | nên có |
| ⭐ g_throw | 10–12 | 14 fps | Bốc tảng băng từ sàn và ném | nên có |
| ⭐ g_turn | 6 | 14 fps | Quay người (trái ↔ phải) | tùy chọn |

### C. Tim Băng (dùng chung 2 giai đoạn)

h_glow 22, h_flash 23, h_crack 22, h_cracked 21, h_shatter 19: ✅ đều đã có.

### D. Hiệu ứng

| Tên | Khung | Nội dung | Trạng thái |
|---|---|---|---|
| a_hand, x_shadow | 25, 13 | Bàn tay băng + bóng dưới đất | ✅ có |
| x_ball, x_impact | 9, 6 | Tảng băng bay + vỡ | ✅ có |
| ⭐ fx_frost_wave | 8, lặp | **Sóng băng chạy dọc sàn** (cao ~30 px, chạy sang trái). Hiện chỉ là nét vẽ tạm | cần vẽ |
| ⭐ fx_breath | 10–12, lặp | Luồng hơi thở (bản cũ chỉ 4 khung, hơi giật) | nên vẽ lại |
| ⭐ fx_stomp | 10 | Vòng băng nổ dưới chân khi dậm (bản cũ 4 khung) | nên vẽ lại |
| ⭐ fx_charge_dust | 6, lặp | Tuyết tung sau chân khi lao | nên có |
| ⭐ fx_ultimate | 12–16 | Bão cuối (bản cũ 4 khung) | nên vẽ lại |
| s_rocks | 15 | Đá băng văng (đang dùng cho ngai vỡ) | ✅ có |

### E. Ưu tiên vẽ

1. ⭐ **t_rise + t_throne_break**: cảnh chuyển giai đoạn, điểm nhấn của trận.
2. ⭐ **g_walk** và ⭐ **g_charge**: giai đoạn 2 cần nhất vì boss giờ đi lại.
3. ⭐ **fx_frost_wave** và ⭐ **t_armslam**: chiêu mới của giai đoạn 1.
4. Các mục "nên có" còn lại.

Gửi ảnh về là mình cắt và lắp vào game như bộ vừa rồi.
