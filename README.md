# Dự án 2 — Từ bài toán đến chứng minh logic với SWI-Prolog

Học phần: Biểu diễn tri thức và tìm kiếm nâng cao (UET.AI2014)

## Thông tin sinh viên

| Mục | Giá trị |
|---|---|
| Họ tên | Dương Hoàng Bảo |
| MSSV | 25022785 |
| Chữ số cuối MSSV | 5 |
| Phiên bản đề | **V1 — Trí tuệ nhân tạo** |
| SWI-Prolog đã dùng để chạy | `<SWI-Prolog 10.0.2 (64-bit Windows)>` |
| Môi trường chấm | SWI-Prolog stable 10.0.2 |

## Mô tả ngắn

Chương trình biểu diễn bài toán tư vấn đăng ký học phần (V1) bằng facts F01–F65 và các Horn rule P01, P02, P10–P15, P20–P23. Hệ thống:

- trả lời query bằng SWI-Prolog (`PROVABLE` / `NOT_PROVABLE` / `ERROR`);
- sinh proof có cấu trúc cho mọi query `PROVABLE` (goal, mã Pxx/Fxx, subgoal, phép thế θ cùng việc đổi tên biến, kết luận);
- kiểm tra đồ thị tiên quyết không có chu trình trước khi chạy.

Query được xử lý tổng quát từ chuỗi văn bản, không rẽ nhánh theo mã Qxx, nên chạy được cả query ẩn trên cùng knowledge base.

## Yêu cầu

- SWI-Prolog (khuyến nghị 10.0.2 hoặc tương đương), lệnh `swipl` có trong PATH.
- Không cần thư viện ngoài. Chương trình dùng `library(ugraphs)`, `library(filesex)`, `library(plunit)` đi kèm SWI-Prolog.

## Cấu trúc thư mục

```
P2_25022785_DuongHoangBao/
├── src/
│   ├── knowledge_base.pl   # 65 fact F01–F65 và bảng fact_id/2 (Fxx ↔ fact)
│   ├── rules.pl            # các Horn rule P01, P02, P10–P15, P20–P23 (marker rid/1 gắn mã Pxx)
│   ├── explanation.pl      # kiểm tra chu trình, meta-interpreter sinh proof, in proof
│   └── main.pl             # danh sách query, chạy query tổng quát, ghi kết quả
├── tests/
│   └── tests.pl            # bộ test plunit
├── results/
│   ├── query_results.txt   # kết quả 15 query (Q01–Q10, SQ01–SQ05)
│   ├── proof_qXX.txt       # proof của các query PROVABLE
│   └── errors.log          # lý do của các kết quả ERROR (nếu có)
├── README.md
├── reflection.md
└── report.pdf
```

## Cách chạy

**Luôn chạy từ thư mục gốc của dự án** (thư mục chứa `src/`, `tests/`, `results/`), vì chương trình ghi vào đường dẫn tương đối `results/`.

### Chạy toàn bộ query và sinh kết quả

```
swipl -q -s src/main.pl -g main -t halt
```

Lệnh này:

1. kiểm tra đồ thị tiên quyết `requires/2`; nếu có chu trình thì in `ERROR_CYCLE` và dừng;
2. chạy Q01–Q10 và SQ01–SQ05;
3. ghi `results/query_results.txt`, `results/proof_qXX.txt` và `results/errors.log`.

### Chạy một query bất kỳ (ví dụ query ẩn)

```
swipl -q -s src/main.pl -g "run_text('eligible(ha,hoc_sau)')" -t halt
```

In ra một dòng kết quả cùng định dạng 5 trường, kèm proof nếu query `PROVABLE`. Query có biến cũng dùng được, ví dụ `run_text('eligible(dung,Course)')`.

### Chạy test

```
swipl -q -s tests/tests.pl -g run_tests -t halt
```

Bộ test gồm 18 test plunit:

- 8 test cho query đề bài (Q01, Q03, Q04, Q05, Q06, Q07, Q09, Q10);
- 5 test cho query tự thiết kế SQ01–SQ05;
- 5 test bổ sung: predicate chưa khai báo → `ERROR`, lỗi cú pháp → `ERROR`, phát hiện chu trình, chống hard-code (thêm tạm sinh viên mới rồi dọn lại), và đối chiếu `fact_id/2` với knowledge base.

> Lưu ý: test cũng ghi vào thư mục `results/` (file proof và `errors.log`). Nên chạy lại `main` sau khi chạy test để `results/` về đúng trạng thái nộp.

## Định dạng kết quả

Mỗi dòng của `results/query_results.txt` có đúng 5 trường, ngăn cách bằng ` | `:

```
QUERY_ID | QUERY | BINDINGS | RESULT | PROOF_FILE
Q01 | eligible(an,tri_tue_nhan_tao) | - | PROVABLE | proof_q01.txt
Q06 | eligible(chi,cau_truc_du_lieu) | - | NOT_PROVABLE | -
Q09 | eligible(dung,Course) | Course=[cau_truc_du_lieu, hoc_sau, khai_pha_du_lieu, tri_tue_nhan_tao, xac_suat] | PROVABLE | proof_q09.txt
```

- Ba trạng thái hợp lệ: `PROVABLE`, `NOT_PROVABLE`, `ERROR`. Predicate chưa khai báo, lỗi cú pháp, vòng lặp hoặc vượt giới hạn độ sâu và exception đều cho `ERROR` (kèm lý do trong `errors.log`), không bị đổi thành `NOT_PROVABLE`.
- Query có biến: danh sách binding không trùng lặp (dùng `setof/3`); file proof chứa một proof cho mỗi binding, ngăn cách bằng dòng `--- binding ... ---`.
- Query `NOT_PROVABLE` có `PROOF_FILE` là `-`.

## Quy ước vocabulary

| Predicate | Ý nghĩa |
|---|---|
| `student(S)`, `course(C)` | S là sinh viên, C là học phần |
| `passed(S, C)` | S đã hoàn thành C |
| `requires(C, P)` | P là tiên quyết trực tiếp của C |
| `offered(C)` | C được mở trong học kỳ này |
| `course_area(C, A)` | C thuộc lĩnh vực A |
| `interested(S, A)` | S quan tâm lĩnh vực A |
| `career_goal(S, A)` | mục tiêu nghề nghiệp của S thuộc lĩnh vực A |
| `foundation_elective(C)` | C là học phần tự chọn nền tảng |
| `prerequisite(P, C)` | P là tiên quyết (trực tiếp hoặc gián tiếp) của C |
| `eligible(S, C)`, `recommended(S, C)`, `priority_recommend(S, C)`, `candidate(S, C)` | các quan hệ suy diễn theo P10–P23 |

Constant dùng đúng bảng của đề: sinh viên `an, binh, chi, dung, ha`; học phần `lap_trinh, toan_roi_rac, cau_truc_du_lieu, xac_suat, tri_tue_nhan_tao, khai_pha_du_lieu, hoc_sau, do_an_ai`; lĩnh vực `nen_tang, ai, data`.

## Một số quyết định thiết kế

- Mỗi học phần có một rule `eligible` riêng (P10–P15), liệt kê rõ các học phần phải hoàn thành; không dùng `forall/2`, `\+` hay negation-as-failure trong `knowledge_base.pl` và `rules.pl`.
- Marker `rid(pXX)` là subgoal đầu tiên của mỗi rule để proof engine biết mã Pxx; còn mã Fxx lấy từ bảng `fact_id/2`.
- Proof engine (`explanation.pl`) là meta-interpreter có giới hạn độ sâu và phát hiện vòng lặp qua biến thể của goal tổ tiên. Kết quả của nó luôn được đối chiếu với `call/1` của SWI-Prolog; nếu hai bên lệch nhau thì kết quả là `ERROR`.
- Nhánh rule thất bại được ghi lại trong proof (ví dụ Q05: P22 thất bại ở `interested(binh,data)`, sau đó P23 thành công nhờ F65).

## Hạn chế đã biết

- Do không dùng negation-as-failure, `eligible/2` không loại các học phần sinh viên đã hoàn thành. Vì vậy Q09 liệt kê cả những học phần Dũng đã học.
- Chương trình giả định dữ liệu tiên quyết không có chu trình (đã có bước kiểm tra); với đồ thị có chu trình, chương trình dừng với `ERROR_CYCLE`.
- Chương trình phải chạy từ thư mục gốc dự án vì dùng đường dẫn tương đối `results/`.

## Tài liệu kèm theo

- `report.pdf`: báo cáo (phần chính và phụ lục bảng ánh xạ).
- `reflection.md`: phản ánh cá nhân (mô hình hóa, lỗi đã sửa, việc sử dụng AI).
