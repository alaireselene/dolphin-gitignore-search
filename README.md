# Dolphin Gitignore Project Search

Tìm theo tên và nội dung trong project, kể cả ngoại lệ `!keep.tmp`.

https://github.com/user-attachments/assets/0f51db8b-b034-44de-96cc-00ba1fa4e247

Override này làm cho tìm kiếm From Here native của Dolphin trong `~/Projects` dùng worker dựa trên fd, nhờ đó tôn trọng `.gitignore` lồng nhau và các ngoại lệ, đồng thời tìm được cả tên lẫn nội dung file. Tìm Everywhere vẫn dùng Baloo. Ba đường khởi chạy shell, desktop launcher và File Manager D-Bus được override để cùng dùng worker này. [Patch worker](project-search.patch)

## Điều kiện

Cần Fedora KDE Plasma 6 chạy Wayland với Dolphin/KIO Extras 26.08.3, KF6 KIO 6.32.0 và Qt 6.11.2, cùng một phiên KDE đang hoạt động. Cài fd nếu máy chưa có

```bash
sudo dnf install fd-find gcc-c++ rpm cpio patch curl
```

Worker chỉ chuyển sang fd bên dưới `~/Projects`; ngoài phạm vi đó hành vi stock giữ nguyên.

## Cài lại sau khi reset máy

Build trước rồi mới cài, đều chạy bằng người dùng desktop và không dùng `sudo`

```bash
cd /path/to/dolphin-gitignore-search
./build.sh
./install.sh
```

`build.sh` tải các Fedora development RPM tương ứng với Qt/KF6 đang cài vào thư mục người dùng, sau đó biên dịch worker. Không cần cài development RPM bằng `dnf` và không nên chạy build bằng root. [Build script](build.sh)

## Kiểm tra nhanh

Trong Dolphin mở một thư mục con dưới `~/Projects`, dùng From Here, rồi tìm một tên file và một chuỗi có trong nội dung file. Kiểm tra rằng file bị `.gitignore` loại trừ không xuất hiện, còn ngoại lệ được giữ lại. Thử Everywhere để xác nhận đường Baloo vẫn riêng biệt. Các cửa sổ Dolphin đã mở trước khi cài cần đóng và mở lại từng cửa sổ.

Sau bước build, chạy `python3 check-search.py "$PWD/build/plugin"` để thử worker với một Git repo tạm. Bài kiểm tra dùng bộ tìm kiếm của Dolphin và tự thu dọn repo thử.

## Gỡ cài đặt và giới hạn nâng cấp

```bash
./uninstall.sh
```

Trình gỡ khôi phục ba đường launch về stock. Bản patch ghim mã nguồn KIO Extras 26.08.3. Trình build lấy header khớp với KF6 và Qt trên máy. Nếu KIO Extras đổi phiên bản, cần chuyển patch sang bản nguồn mới trước khi build lại. [Checksum upstream](upstream.sha256)
