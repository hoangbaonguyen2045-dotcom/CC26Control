# CC26Control (iOS 26 Control Center for iOS 16.7.16 Roothide)

Tweak jailbreak **roothide** dành cho **iOS 16.7.16** giúp mang giao diện **Liquid Glass** và khả năng tùy chỉnh Control Center của **iOS 26** xuống iOS 16.

## Tính năng chính
- **Liquid Glass Material**: Lớp kính mờ thời gian thực, viền sáng phản chiếu (`specular rim`) và hiệu ứng nghiêng nhẹ theo chuyển động máy.
- **Chế độ chỉnh sửa iOS 26**: Nhấn nút `+` ở góc trên trái hoặc nhấn giữ vùng trống để kéo thả vị trí, nhấn `-` để xóa, kéo góc dưới phải để đổi kích thước (`1x1`, `2x1`, `3x1`, `4x1`, `1x2`, `2x2`), và nhấn **Thêm điều khiển** để thêm module mới.
- **Nút Nguồn góc trên phải**: Nhấn giữ nút nguồn để mở thanh trượt tắt máy.
- **Nhiều trang & thanh cuộn bên phải**: Vuốt lên/xuống hoặc chạm vào thanh biểu tượng bên phải để chuyển nhanh giữa các trang điều khiển.
- **Tương thích Roothide**: Sử dụng `THEOS_PACKAGE_SCHEME = roothide` và `jbroot(...)` cho đường dẫn preferences và `sbreload`.

## Cách biên dịch (Build)
Yêu cầu đã cài đặt **roothide/theos** trên macOS/Linux/iOS:

```bash
cd CC26Control
make clean package FINALPACKAGE=1
```

File `.deb` đầu ra nằm trong thư mục `packages/` (kiến trúc `iphoneos-arm64e` / `roothide`). Cài đặt qua **Sileo** hoặc **Zebra** và respring máy.
