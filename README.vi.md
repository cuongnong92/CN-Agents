# CN-Agents

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Platform: macOS | Windows](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-lightgrey)
![Skills: 2](https://img.shields.io/badge/skills-2-brightgreen)
![Status: experimental](https://img.shields.io/badge/status-experimental-orange)

<p align="center">
  <a href="README.md"><img alt="English" src="https://img.shields.io/badge/English-6e7781?style=for-the-badge"></a>
  <a href="README.vi.md"><img alt="Tiếng Việt" src="https://img.shields.io/badge/Tiếng%20Việt-2ea44f?style=for-the-badge"></a>
  <a href="README.zh-CN.md"><img alt="中文" src="https://img.shields.io/badge/中文-6e7781?style=for-the-badge"></a>
</p>

Hai skill dành cho người muốn AI agent làm việc thật sự, không chỉ trả lời câu hỏi. `orchestrator-orca` biến agent của bạn thành người điều phối dự án: giao việc cho các agent khác, kiểm tra kết quả rồi báo cáo lại. `ask-chatgpt` cho agent hỏi ChatGPT khi câu trả lời không nằm trong repo. Cả hai chạy trên Windows và macOS, với Claude Code, Codex CLI và mọi agent đọc được thư mục `SKILL.md`.

AI agent hiện nay đã viết code và xử lý các tác vụ hằng ngày rất tốt. Phần còn thiếu là lớp bao quanh chúng: ai được phép làm gì, ai giao việc, và các agent chuyển kết quả cho nhau cũng như kiểm tra lẫn nhau ra sao. Các skill trong repo này nhắm vào lớp đó: phân quyền, điều phối và cách các agent tương tác với nhau, để nhiều agent cùng làm cho ra kết quả tốt hơn từng agent làm riêng lẻ.

> **Lưu ý:** đây là bộ công cụ cá nhân, chia sẻ nguyên trạng. Hãy đọc [Trước khi cài](#trước-khi-cài): cả hai skill đều có yêu cầu bắt buộc, và một skill có hành vi bạn có thể không ngờ tới.

## Dành cho ai

- **Chủ dự án cá nhân, kể cả người không biết code.** Bạn mô tả kết quả muốn có bằng lời thường, orchestrator tự quyết định cách làm và chỉ làm phiền bạn ở các bước rủi ro.
- **Lập trình viên đang chạy nhiều agent** và mệt vì phải chuyển kết quả qua lại bằng tay, hoặc không muốn tin câu "test đã pass" khi không có bằng chứng.
- **Ai muốn có ý kiến thứ hai** từ một hãng AI khác trước khi code vào repo.

Bạn không cần biết skill, model hay agent nào hợp với việc nào. Orchestrator chọn từ những gì bạn đã cài.

## Dùng để làm gì

Bạn giao cho `orchestrator-orca` một việc, ví dụ "thêm giới hạn tần suất cho API công khai". Nó tự làm rõ yêu cầu, đánh giá quy mô, giao cho các worker agent làm trong các bản sao riêng của repo, nhờ agent của hãng còn lại (Claude hoặc Codex) review, rồi báo cáo ngắn kèm bằng chứng. Thư mục làm việc của bạn không bị đụng tới. Push, merge, deploy chỉ diễn ra khi bạn đồng ý.

`ask-chatgpt` lo nửa còn lại: những câu hỏi mà đáp án nằm ngoài kia (luật, thị trường, sản phẩm, thông tin mới). Agent trò chuyện ngắn với ChatGPT và để lại một bản brief một trang cho các agent khác dùng tiếp.

## Điểm vượt trội

Orchestrator không phải một script "chạy nhiều agent" chung chung. Nó giữ lại một số phương pháp làm việc từ các dự án agent-skill nổi tiếng ([Superpowers](https://github.com/obra/superpowers), [mattpocock/skills](https://github.com/mattpocock/skills), cùng ý tưởng tham khảo từ [Everything Claude Code (ECC)](https://github.com/affaan-m/ECC), [agent-skills của Addy Osmani](https://github.com/addyosmani/agent-skills) và [gstack](https://github.com/garrytan/gstack)) và bỏ phần còn lại, nên quy trình đủ đơn giản để giao cho người không chuyên.

- **Làm rõ trước khi làm.** Yêu cầu mơ hồ đi qua một vòng phỏng vấn ngắn (`grilling`, `domain-modeling`) do chính orchestrator trả lời dựa trên repo và lời bạn nói, mỗi vòng được lưu vào `frontier.md`. Thông tin tài liệu và endpoint lấy từ tìm kiếm web kèm URL dẫn nguồn; câu cần nhận định hay động não thì hỏi ChatGPT qua `ask-chatgpt`. Bạn không bị hỏi ngược.
- **Quy trình vừa với quy mô.** Sửa một dòng thì không cần spec. Tính năng mới đi qua thiết kế, spec, kế hoạch, làm từng task và review (quy trình của Superpowers). Dự án nhiều phần được chia thành các luồng chạy song song khi không sửa chung file.
- **Người review đến từ hãng khác.** Codex review việc của Claude và ngược lại. Thay đổi liên quan đến xác thực, dữ liệu, file, bí mật hay thanh toán còn bị kiểm tra thêm về bảo mật, migration và hợp đồng API.
- **Ít làm phiền, nhưng dừng đúng chỗ.** Quyết định được xếp thành bốn loại; chỉ push, merge, deploy và xóa dữ liệu không khôi phục được mới đến tay bạn. Quyết định khó (duyệt spec hoặc kế hoạch, sửa spec đã duyệt hay hợp đồng đã chốt) luôn được hỏi advisor ngay trong lượt đó.
- **Orchestrator tự kiểm tra.** Lead xin duyệt spec, rồi xin duyệt kế hoạch. Ở bước duyệt spec, orchestrator tự kiểm tra; ở bước duyệt kế hoạch, một challenger độc lập (lớp 0) review chéo cả spec lẫn kế hoạch. Advisor không bắt buộc: orchestrator tự quyết có hỏi hay không, tối đa một lần cho mỗi bước duyệt. Sau khi bị yêu cầu sửa, lead phải xin duyệt lại; orchestrator tự quyết lần duyệt lại bằng cách đối chiếu diff với từng phát hiện, không mở challenger mới và không hỏi lại advisor (tối đa 2 vòng sửa). Review chéo hãng (lớp 3) chạy một lượt sau khi lead hoàn thành toàn bộ kế hoạch; ở bước này orchestrator được hỏi advisor tối đa một lần, chỉ khi có lỗi nghiêm trọng (Critical). Sau mỗi lần khởi động worker, orchestrator xác nhận worker thật sự đã chạy (Orca/Codex có lỗi đã biết: brief được dán nhưng chưa gửi đi). Mỗi báo cáo `worker_done` được đối chiếu với head SHA trước khi nhận, và mọi con số trong báo cáo đều ghi rõ ai đã chạy lệnh. Các bước này nằm trong [`coordinator-checks.md`](skills/orchestrator-orca/references/coordinator-checks.md). Các luồng nối tiếp có thể bắt đầu khi nhánh trước còn đang được review chéo hãng; phát hiện được chuyển cho lead kế tiếp. Reviewer và challenger được giải phóng ngay khi review xong.
- **Báo cáo luôn có bằng chứng.** Mỗi khẳng định đi kèm lệnh và số liệu tại một commit SHA, và báo cáo nêu rõ điều chưa kiểm chứng.
- **Chạy lại được.** Quyết định và trạng thái được lưu theo từng lần chạy, nên `/orchestrator-orca resume` tiếp tục được sau sự cố.
- **Agent nào, ngôn ngữ nào cũng được.** Model được đọc từ các agent đã cài, không ghi cứng. Bạn viết bằng tiếng gì thì nhận báo cáo bằng tiếng đó.

Trong thử nghiệm của tôi, coordinator có `orchestrator-orca` đạt **32/35 tiêu chí, so với 16/35 khi không có**. Các tiêu chí gồm những câu như "có báo cáo bằng chứng không", "có hỏi trước bước rủi ro không", "có review không".

| Tình huống | Không có skill | Có skill |
|---|---|---|
| Sửa nhỏ trong thư mục đang có thay đổi chưa commit | 3/8 | 8/8 |
| Tính năng thông thường | 0/8 | 6/7 |
| Câu hỏi nghiên cứu ngoài repo | 3/7 | 7/7 |

Đây là các kịch bản viết sẵn, chấm đạt hoặc không đạt, cộng vài lần chạy thật; không phải benchmark về chất lượng code hay chi phí. Chi tiết và giới hạn nằm ở phần [Test evidence](README.md#test-evidence) (tiếng Anh). Một lần chạy thật cỡ lớn trên repo khác (2026-11-29) đã lộ 25 lỗ hổng trong cách orchestrator làm việc; các bản sửa đã vào skill và kịch bản S13, nhưng chưa chạy lại thật. Xem [`live-crypto-backtest-audit.md`](tests/orchestrator-orca/results/live-crypto-backtest-audit.md).

## Bạn nhận được gì

| Skill | Kết quả cho bạn |
|---|---|
| `orchestrator-orca` | Bạn mô tả việc một lần. Các worker agent làm trong bản sao riêng của repo, hãng còn lại review, bạn nhận một báo cáo ngắn và một nhánh kết quả. |
| `ask-chatgpt` | Agent hỏi ChatGPT một câu hỏi ngoài đời thực, trao đổi tối đa 4 tin nhắn, và đưa bạn `brief.md` đánh dấu từng nhận định là đã kiểm chứng, chưa kiểm chứng hoặc đang tranh cãi. |

## Cách dùng

1. **Cài đặt** (khoảng một phút):

   ```bash
   git clone https://github.com/cuongnong92/CN-Agents.git
   cd CN-Agents
   ./install.sh                                            # macOS / Linux
   powershell -ExecutionPolicy Bypass -File install.ps1    # Windows
   ```

2. **Khởi động lại agent**, rồi nói bằng lời thường:

   > /orchestrator-orca thêm giới hạn tần suất cho API công khai
   >
   > Hỏi ChatGPT quy định VAT hiện hành với phần mềm SaaS bán cho người tiêu dùng EU, rồi đưa tôi bản brief.

3. **Xem kết quả.** `orchestrator-orca` cho bạn một nhánh, một báo cáo và một bản ghi lần chạy. `ask-chatgpt` cho bạn một `brief.md`.

Nếu agent không có lệnh gạch chéo, hãy nói "dùng skill orchestrator-orca để ...". Sau sự cố hoặc khi mở phiên mới: `/orchestrator-orca resume`.

## Yêu cầu

| Skill | Cần có |
|---|---|
| `orchestrator-orca` | Orca (ứng dụng desktop và CLI) cùng một hoặc nhiều agent mà Orca khởi động được; các skill Superpowers. Tùy chọn: `grilling`, `domain-modeling`, `ask-chatgpt` |
| `ask-chatgpt` | **macOS:** Orca CLI (`orca computer`), Xcode command line tools, ứng dụng ChatGPT hoặc Safari. **Windows:** Python 3, PowerShell có sẵn, ứng dụng ChatGPT hoặc Chrome/Edge |

Một agent là đủ để làm việc. Review ngoài chỉ chạy trên Claude hoặc Codex, ở hãng không viết code; thiếu agent đó thì bước review bị bỏ qua và báo cáo nói rõ. Hướng dẫn thiết lập chi tiết, chọn model theo bậc và xử lý lỗi nằm trong [README tiếng Anh](README.md#how-orchestrator-orca-works).

## Trước khi cài

1. **Chỉ macOS và Windows (`ask-chatgpt`).** Skill điều khiển giao diện ChatGPT qua accessibility API của macOS hoặc UI Automation của Windows. Đã kiểm chứng: Safari trên macOS, Chrome trên Windows; ứng dụng desktop được ưu tiên.
2. **Skill gửi văn bản tới bên thứ ba (`ask-chatgpt`).** File ngữ cảnh được gõ vào ChatGPT. Skill yêu cầu agent giữ nội dung chung chung (không code, bí mật hay tên nội bộ), nhưng **bạn chịu trách nhiệm về những gì rời khỏi máy mình**. Đừng dùng cho việc bảo mật mà bạn không dán vào ChatGPT được.
3. **Tự động hóa giao diện dễ gãy (`ask-chatgpt`).** Nó phụ thuộc vào giao diện ChatGPT hiện tại và tạm chiếm bàn phím. Hãy chờ lỗi mỗi khi ChatGPT cập nhật.
4. **Brief vẫn bằng tiếng Anh (`orchestrator-orca`).** Orchestrator trả lời bằng ngôn ngữ của bạn; brief, log và tin nhắn giữa các worker giữ tiếng Anh để các agent dùng chung một ngôn ngữ làm việc.
5. **Tốn token và hạn mức.** Orchestrator khởi động nhiều worker, gồm cả reviewer ngoài trên Claude hoặc Codex. Lần chạy lớn có thể đắt.
6. **Có cổng kiểm soát nhưng không có sandbox.** Orchestrator hỏi trước khi push, merge, deploy hay xóa dữ liệu, nhưng đó là chỉ dẫn cho model, không phải bảo đảm kỹ thuật. Chỉ chạy trong repo mà bạn yên tâm để agent sửa worktree.
7. **Một số phần chưa kiểm chứng thực tế.** Chạy song song nhiều lead, resume sau sự cố, thử lại khi mất worker, coordinator không phải Claude, và đường chạy macOS mới chỉ được kiểm tra trên giấy.

## Giấy phép

[MIT](LICENSE) © 2026 Cuong Nong
