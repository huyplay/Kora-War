# Hướng dẫn triển khai Production (Docker + Caddy HTTPS)

Tài liệu triển khai Kora War (Arena v2) lên VPS/Cloud bằng Docker Compose và Caddy tự động cấp chứng chỉ TLS/HTTPS.

---

## 1. Yêu cầu hệ thống

- **VPS / Máy chủ Linux** (Ubuntu 22.04/24.04 hoặc Debian 12, tối thiểu 1 vCPU / 1 GB RAM).
- **Docker** + **Docker Compose v2** (`docker compose`).
- **Tên miền (Domain)** trỏ bản ghi DNS `A` (hoặc `AAAA`) về IP công khai của VPS; mở cổng TCP **80** và **443** trên firewall.

---

## 2. Biến môi trường

Tạo file `.env` trong thư mục `deploy/` (không đưa vào Git):

```env
DOMAIN=korawar.example.com
KORA_ADMIN_PASSWORD=thay-bang-mat-khau-manh-it-nhat-16-ky-tu
```

Các biến được cấu hình sẵn trong `Dockerfile` và `deploy/docker-compose.yml`:

| Biến | Giá trị mặc định | Ý nghĩa |
|---|---|---|
| `KORA_HOST` | `0.0.0.0` | Địa chỉ lắng nghe của server Node (local dev mặc định `127.0.0.1`) |
| `PORT` | `8787` | Cổng HTTP nội bộ sau reverse proxy |
| `KORA_DATA_DIR` | `/data` | Thư mục lưu SQLite (`kora.sqlite`) và asset nhị phân |
| `KORA_SECURE_COOKIE` | `1` | Gắn cờ `Secure` cho cookie `kw_player` và `kw_admin` trên HTTPS |
| `KORA_PUBLIC_ORIGIN` | `https://${DOMAIN}` | Danh sách origin hợp lệ (phân tách bằng dấu phẩy `,`) cho CORS/CSRF check |
| `KORA_ADMIN_PASSWORD` | *(bắt buộc đặt)* | Mật khẩu trang quản trị `/admin` (tránh để tự sinh trong container) |

---

## 3. Khởi chạy lần đầu

```sh
cd deploy
docker compose up -d --build
```

Sau khi container `app` báo healthy:

1. **(Tùy chọn) Nhập bộ 20 model 3D Riot/Khada vào volume `/data`:**
   ```sh
   docker compose exec app npm run assets:import
   ```
   Lệnh này tải tuần tự 20 model tướng, trụ, lõi và sprite về `/data/source-assets/`, nén bản mobile và phát hành binding vào SQLite.
2. Truy cập `https://<DOMAIN>` để chơi và `https://<DOMAIN>/admin` để mở Content Studio.

---

## 4. Sao lưu dữ liệu (Backup SQLite)

Dữ liệu người chơi, tài khoản, điểm Elo (`ratings`, `ranked_results`), ví và cấu hình nằm trong volume Docker `kora_data` (`/data/kora.sqlite`).

Sao lưu an toàn khi container đang chạy bằng SQLite online backup hoặc snapshot volume:

```sh
mkdir -p backups
docker compose exec app node -e "
  const { DatabaseSync } = require('node:sqlite');
  const db = new DatabaseSync('/data/kora.sqlite');
  db.exec(\"VACUUM INTO '/data/kora-backup.sqlite'\");
"
docker compose cp app:/data/kora-backup.sqlite ./backups/kora-$(date +%F-%H%M).sqlite
docker compose exec app rm -f /data/kora-backup.sqlite
```

---

## 5. Giới hạn kiến trúc hiện hành (1 Process)

- **PvP & Hàng chờ Xếp hạng (`PvpRooms`, `MatchmakingQueue`) nằm trong bộ nhớ của một process Node.**
- Không scale ngang thành nhiều replica `app` nếu chưa chuyển trạng thái phòng sang store dùng chung.
- Khi restart container `app`: các phòng PvP/xếp hạng đang diễn ra sẽ mất, nhưng tài khoản, MMR (`ratings`), lịch sử kết quả (`ranked_results`), ví và thẻ của người chơi được giữ nguyên trong SQLite.
- Nếu chạy `docker build` trên máy local chỉ để kiểm tra image: `docker build -t kora-war .` (xác minh `GET /api/health` trả `{"ok":true}`).
- **Ghi chú kiểm chứng:** Trên máy phát triển hiện tại, Docker CLI có sẵn nhưng Docker daemon chưa chạy (`DOCKER_DAEMON_OFF`), nên chưa chạy lệnh `docker build -t kora-war .` thực tế; hãy chạy kiểm chứng build trên máy có Docker daemon đang hoạt động trước khi triển khai.
