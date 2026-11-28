# Phản ánh cá nhân — Dự án 2 (V1 — Trí tuệ nhân tạo)

Họ tên: Dương Hoàng Bảo · MSSV: 25022785 · Học phần: UET.AI2014

## 1. Mô hình hóa: từ câu tự nhiên đến Horn clause

Điều tôi học được rõ nhất là việc chuyển câu tiếng Việt thành logic không phải dịch từng từ. Mỗi câu chính sách phải được đọc ba lần: ai là biến, ai là hằng, và điều kiện nào thật sự nằm trong thân luật.

- **Tách dữ kiện và suy diễn.** 9 vị từ dữ kiện chứa 65 fact F01–F65; 5 vị từ suy diễn (`prerequisite`, `eligible`, `recommended`, `priority_recommend`, `candidate`) chỉ xuất hiện ở đầu luật. Tách như vậy giúp mỗi lỗi dễ định vị hơn: sai kết quả thì hoặc thiếu/sai fact, hoặc sai luật.
- **Thứ tự tham số quan trọng.** `requires(Course, Prereq)` nhưng `prerequisite(Prereq, Course)` đảo ngược nhau. Nếu viết P02 mà không để ý, rất dễ nối sai chuỗi `requires(C,M)` với `prerequisite(P,M)`. Tôi đã đối chiếu từng luật với ví dụ F34 trong đề.
- **Biến chỉ có trong thân luật.** Ở P20 và P21, biến `A` (lĩnh vực) không xuất hiện ở đầu luật. Về logic đó là lượng từ tồn tại trong điều kiện; về chương trình nó là biến trung gian được gán khi chứng minh `course_area(C,A)`. Chính chỗ này làm tôi hiểu vì sao θ đầu và θ đầy đủ khác nhau.
- **Đệ quy và thứ tự literal.** Với P02, đặt `requires(C,M)` trước `prerequisite(P,M)` thì Prolog có điểm tựa (một fact cụ thể) trước khi đệ quy, nên không bị đệ quy trái. Với đồ thị có chu trình thì cách này vẫn không đủ, nên chương trình có thêm bước kiểm tra chu trình bằng `top_sort` trước khi chạy.
- **Thứ tự các rule cùng đầu.** Q05 chỉ cho ra proof đúng yêu cầu (thất bại ở P22 rồi thành công ở P23) vì P22 đứng trước P23 trong file. Thứ tự clause là một phần ngữ nghĩa của chương trình Prolog chứ không chỉ là cách trình bày.

## 2. Những vấn đề kỹ thuật gặp phải và cách xử lý

1. **Proof phải hiển thị tên biến gốc.** `clause/2` trả về bản sao biến mới, nhưng mất tên `S`, `C`, `M`. Để in được “rule gốc” và “rule đã đổi tên” (`S_1`, `C_1`…), proof engine bắt tên biến khi nạp `rules.pl` bằng `term_expansion`, nên `explanation.pl` phải được nạp trước `rules.pl`.
2. **θ đầy đủ khác θ đầu.** θ đầu chỉ ghi phép thế khi hợp nhất goal với head (ví dụ `{S_1/an, C_1/tri_tue_nhan_tao}`). Biến chỉ có trong thân như `A_1` chỉ có giá trị sau khi chứng minh xong các subgoal, nên θ đầy đủ phải chụp lại sau đó.
3. **Ghi lại nhánh thất bại.** Meta-interpreter phải nhớ rule nào đã thử, subgoal đầu tiên nào không chứng minh được (ở Q05 là `interested(binh,data)`), rồi mới đi tiếp sang rule kế tiếp.
4. **Không để lỗi biến thành NOT_PROVABLE.** Predicate chưa khai báo, lỗi cú pháp, vượt độ sâu hoặc vòng lặp đều phải cho `ERROR` và ghi lý do vào `errors.log`. Các vị từ dữ kiện được khai báo `:- dynamic` để thiếu fact chỉ cho NOT_PROVABLE, còn `foo(an)` mới cho `ERROR`.
5. **Hai nguồn sự thật phải khớp.** `fact_id/2` là bảng riêng nên có thể lệch với 65 fact thật. Tôi thêm test đối chiếu hai chiều thay vì tin vào việc gõ đúng.
6. **Hard-code.** Chương trình không rẽ nhánh theo mã Qxx. Test chống hard-code thêm tạm sinh viên mới `em` và kiểm tra kết quả `eligible(em,cau_truc_du_lieu)` đổi từ NOT_PROVABLE sang PROVABLE.

## 3. Điều tôi chưa giải quyết được

- **Q09 liệt kê cả học phần Dũng đã học** (Trí tuệ nhân tạo, Xác suất, Cấu trúc dữ liệu). Đề cấm negation-as-failure nên không có cách loại học phần đã hoàn thành bằng luật Horn thuần. Tôi giữ kết quả này vì nó khớp với kết quả mong đợi của đề, và ghi rõ trong README và report như một hạn chế chứ không giấu đi.
- **Thế giới đóng.** NOT_PROVABLE chỉ có nghĩa là “không chứng minh được từ KB”. Ví dụ Q07 không nói Bình không nên học Khai phá dữ liệu, chỉ nói KB không cho phép suy ra điều đó.
- Mỗi binding của query có biến chỉ được một proof, dù Q10 có nhiều đường suy ra.

## 4. Việc sử dụng AI

Tôi dùng trợ lý AI ở hai việc:

- **Viết mã nguồn.** Tôi đưa cho AI một prompt đặc tả chi tiết (ràng buộc, bảng constant, F01–F65, P01–P23, query, cấu trúc thư mục) và nhờ viết các file `.pl`, `tests.pl` và `README.md`. Phần `reflection.md` và `report.pdf` đề ghi là do tôi tự viết nên không nằm trong prompt đó.
- **Soạn nháp report và reflection.** AI giúp tôi dựng khung báo cáo, bảng ánh xạ ở phụ lục và bản nháp văn bản từ mã nguồn và kết quả chạy; tôi đọc lại và đối chiếu số liệu với kết quả thật.

Tôi không xem mã do AI sinh ra là đúng mặc định. Cách tôi kiểm tra:

- chạy `main` rồi đối chiếu từng dòng của `query_results.txt` với bảng kết quả mong đợi của đề (15 dòng, 5 trường; Q09 có 5 binding, Q10 có 6 binding);
- đọc `proof_q03.txt` và `proof_q05.txt` để xem đủ năm mục ở mỗi bước, Q03 có ít nhất ba lần áp rule, Q05 có nhánh P22 thất bại;
- chạy 18 test `plunit`;
- thử query ngoài danh sách (`foo(an)`, `eligible(an,`) để chắc chắn lỗi cho `ERROR`.

Điều AI làm tốt là sinh nhanh khung mã và bảng ánh xạ dài như 65 fact. Điều tôi phải tự làm là hiểu vì sao mỗi luật đúng (thứ tự tham số, đệ quy, biến trong thân luật) và kiểm tra lại kết quả, vì lỗi nhỏ ở thứ tự tham số hay thứ tự clause vẫn cho chương trình chạy được nhưng cho kết quả sai.

## 5. Nếu làm lại

- Thêm vị từ `not_passed/2` hoặc tách một lớp truy vấn riêng để loại học phần đã học khỏi Q09, đồng thời ghi rõ lớp này dùng NAF ngoài `rules.pl`.
- Cho phép liệt kê nhiều proof cho cùng một binding để thấy hết các đường suy ra tiên quyết.
- Dùng đường dẫn tuyệt đối tính từ vị trí file nạp để chương trình không phụ thuộc thư mục đang chạy.