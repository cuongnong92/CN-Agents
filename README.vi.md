# CN-Agents

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Platform: macOS | Windows](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-lightgrey)
![Skills: 4](https://img.shields.io/badge/skills-4-brightgreen)
![Status: experimental](https://img.shields.io/badge/status-experimental-orange)

<p align="center">
  <a href="README.md"><img alt="English" src="https://img.shields.io/badge/English-6e7781?style=for-the-badge"></a>
  <a href="README.vi.md"><img alt="Tiếng Việt" src="https://img.shields.io/badge/Tiếng%20Việt-2ea44f?style=for-the-badge"></a>
  <a href="README.zh-CN.md"><img alt="中文" src="https://img.shields.io/badge/中文-6e7781?style=for-the-badge"></a>
</p>

Bốn skill dành cho người muốn AI agent làm việc thật sự, không chỉ trả lời câu hỏi. `orchestrator-orca` biến agent của bạn thành người điều phối dự án: giao việc cho các agent khác, kiểm tra kết quả rồi báo cáo lại. `orchestrator-claude` và `orchestrator-codex` chạy cùng mô hình điều phối đó mà không cần Orca, bằng công cụ có sẵn của Claude Code hoặc Codex. `ask-chatgpt` cho agent hỏi ChatGPT khi câu trả lời không nằm trong repo. Cả bốn chạy trên Windows và macOS; `orchestrator-orca` và `ask-chatgpt` dùng được với Claude Code, Codex CLI và mọi agent đọc được thư mục `SKILL.md`.

AI agent hiện nay đã viết code và xử lý các tác vụ hằng ngày rất tốt. Phần còn thiếu là lớp bao quanh chúng: ai được phép làm gì, ai giao việc, và các agent chuyển kết quả cho nhau cũng như kiểm tra lẫn nhau ra sao. Các skill trong repo này nhắm vào lớp đó: phân quyền, điều phối và cách các agent tương tác với nhau, để nhiều agent cùng làm cho ra kết quả tốt hơn từng agent làm riêng lẻ.

> **Lưu ý:** đây là bộ công cụ cá nhân, chia sẻ nguyên trạng. Hãy đọc [Trước khi cài](#trước-khi-cài): skill nào cũng có yêu cầu bắt buộc, và vài skill có hành vi bạn có thể không ngờ tới.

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
- **Orchestrator tự kiểm tra.** Lead xin duyệt spec, rồi xin duyệt kế hoạch. Ở bước duyệt spec, orchestrator tự kiểm tra; ở bước duyệt kế hoạch, một challenger độc lập (lớp 0, model bậc smart của hãng kia ở mức `high`) review chéo cả spec lẫn kế hoạch. Advisor không bắt buộc: orchestrator tự quyết có hỏi hay không, tối đa một lần cho mỗi bước duyệt. Sau khi bị yêu cầu sửa, lead phải xin duyệt lại; orchestrator tự quyết lần duyệt lại bằng cách đối chiếu diff với từng phát hiện, không mở challenger mới và không hỏi lại advisor (tối đa 2 vòng sửa). Review chéo hãng (lớp 3) chạy một lượt sau khi lead hoàn thành toàn bộ kế hoạch; ở bước này orchestrator được hỏi advisor tối đa một lần, chỉ khi có lỗi nghiêm trọng (Critical). Sau mỗi lần khởi động worker, orchestrator xác nhận worker thật sự đã chạy (Orca/Codex có lỗi đã biết: brief được dán nhưng chưa gửi đi). Mỗi báo cáo `worker_done` được đối chiếu với head SHA trước khi nhận, và mọi con số trong báo cáo đều ghi rõ ai đã chạy lệnh. Các bước này nằm trong [`coordinator-checks.md`](skills/orchestrator-orca/references/coordinator-checks.md). Các luồng nối tiếp có thể bắt đầu khi nhánh trước còn đang được review chéo hãng; phát hiện được chuyển cho lead kế tiếp. Reviewer và challenger được giải phóng ngay khi review xong.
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
| `orchestrator-claude` | Như trên, chỉ trong Claude Code: các subagent làm trong worktree riêng, Codex CLI review nếu bạn có, bạn nhận báo cáo và nhánh kết quả. Không cần Orca. |
| `orchestrator-codex` | Như trên, chỉ trong Codex: các phiên Codex chạy nền làm trong worktree, Claude CLI review nếu bạn có, bạn nhận báo cáo và nhánh kết quả. Không cần Orca. |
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

## Chọn orchestrator nào?

<!-- orchestrators:which -->
Cả ba dùng chung một mô hình điều phối: làm rõ yêu cầu, đánh giá quy mô, giao cho worker làm trong các worktree riêng, nhờ hãng khác review khi có, rồi báo cáo kèm bằng chứng. Khác nhau ở chỗ cái gì khởi động worker.

| Skill | Chọn khi | Worker | Reviewer ngoài |
|---|---|---|---|
| `orchestrator-orca` | Bạn dùng Orca và muốn mọi agent của Orca làm worker | Các worker agent của Orca (Claude, Codex, Cursor, ...) | Claude hoặc Codex, hãng không viết code |
| `orchestrator-claude` | Bạn chỉ dùng Claude Code | Subagent chạy nền của Claude Code, mỗi cái một worktree | Codex CLI, tùy chọn |
| `orchestrator-codex` | Bạn chỉ dùng Codex | Các phiên `codex exec` chạy nền trong worktree do coordinator tạo | Claude CLI, tùy chọn |

## `orchestrator-claude`

<!-- orchestrator-claude:what -->
`orchestrator-claude` là mô hình điều phối của orca chạy trên công cụ gốc của Claude Code, không cần Orca. Worker là các subagent `Agent` chạy nền với `isolation: "worktree"`, nên mỗi worker viết code làm trong git worktree riêng (reviewer dùng worktree tách rời); các helper chỉ đọc cho nghiên cứu, chuyên gia, advisor dự phòng và ChatGPT delegate không có worktree và chỉ trả lời. Câu hỏi và chỉ dẫn tiếp theo đi qua `SendMessage`. Coordinator chỉ viết brief và bản ghi lần chạy (`decisions.md`, `state.json`) trong `~/.orchestrator-claude/runs/`. Reviewer ngoài và người phản biện kế hoạch là Codex CLI, chạy qua `codex exec`. Công cụ `advisor` gốc là tùy chọn và có giới hạn: tối đa một lần mỗi chỗ, ở bước duyệt spec, duyệt kế hoạch và review cuối, và lần hỏi ở review cuối chỉ dành cho phát hiện Critical. Các quyết định Hard khác (đổi spec đã duyệt hoặc hợp đồng đã đóng băng sau này, cắt phạm vi, worker bị kẹt) vẫn giữ lần hỏi advisor.

### Thiết lập `orchestrator-claude`

<!-- orchestrator-claude:setup -->
- **Coordinator:** Claude Code trên Windows hoặc macOS, có công cụ `Agent` (subagent chạy nền, cô lập bằng worktree) và `SendMessage`.
- **Reviewer ngoài (tùy chọn):** CLI `codex`, đã cài và đăng nhập. Nó phản biện kế hoạch và review chéo hãng; nếu thiếu, xem phần dự phòng bên dưới.
- **Model:** `~/.orchestrator-claude/roster.json` chứa model id theo agent và bậc. Coordinator chỉ đọc, không bao giờ ghi file này. Khi không có bậc nào, log ghi `model: inherit (no roster tiers)` và worker Claude chạy trên model mặc định của agent. Reviewer `codex exec` bên ngoài luôn nhận một model id tường minh được phép; nếu không có, lớp review đó chuyển sang review cùng hãng (giảm độ bao phủ).
- **Bậc và effort:** skill không bao giờ chạy worker trên bậc frontier của Codex; người phản biện kế hoạch dùng bậc smart của Codex ở mức `high`.

### Bắt đầu nhanh với `orchestrator-claude`

<!-- orchestrator-claude:quickstart -->
**1. Cài các skill của repo này** bằng `install.sh` / `install.ps1` rồi khởi động lại Claude Code. Tùy chọn: cài Codex CLI và đăng nhập để `codex --version` chạy được.

**2. Chạy từ repo của bạn**, bằng ngôn ngữ nào cũng được:

> /orchestrator-claude thêm giới hạn tần suất cho API công khai

Sau sự cố, sau khi nén ngữ cảnh hoặc khi mở phiên mới: `/orchestrator-claude resume`.

**Kết quả:** một nhánh kết quả làm trong worktree của subagent tại `<main checkout>/.claude/worktrees/` (worker thêm một dòng `.orchestrator-claude/` vào `.git/info/exclude`, và các helper chỉ đọc sẽ đọc thư mục làm việc của bạn, nhưng file của bạn không bị sửa), báo cáo bằng ngôn ngữ của bạn kèm bằng chứng tại một commit SHA, và bản ghi lần chạy trong `~/.orchestrator-claude/runs/`. Sau khi review cuối kết thúc, coordinator gỡ các worktree của lead và integrator bằng `git worktree remove` thường (không bao giờ `--force`); worktree còn thay đổi chưa commit được giữ lại và liệt kê trong báo cáo kèm lệnh gỡ, các nhánh vẫn còn. Push, PR và merge chờ bạn đồng ý.

### Dự phòng của `orchestrator-claude`

<!-- orchestrator-claude:fallback -->
Khi thiếu Codex CLI, chưa đăng nhập, hoặc nó lỗi sau một lần khởi động lại, một reviewer Claude mới trong worktree riêng đảm nhận lớp review đó. Log và báo cáo ghi đây là độ bao phủ giảm, `reduced coverage: same-vendor review` kèm lý do, không bao giờ tính là review chéo hãng. Khi không có công cụ `advisor`, một subagent chỉ đọc ở bậc frontier đưa lời khuyên thay.

### Xử lý lỗi `orchestrator-claude`

<!-- orchestrator-claude:troubleshooting -->
| Triệu chứng | Cách xử lý |
|---|---|
| Báo cáo ghi `reduced coverage: same-vendor review` | Thiếu Codex CLI hoặc chưa đăng nhập. Cài và đăng nhập để có review chéo hãng. |
| Worker chạy trên model bạn không ngờ | Log ghi `model: inherit (no roster tiers)`: roster chưa có bậc. Thêm id vào `~/.orchestrator-claude/roster.json`. |
| `resume` không tìm thấy gì | Lần chạy được lưu theo repo trong `~/.orchestrator-claude/runs/`; hãy chạy từ cùng repo. |

## `orchestrator-codex`

<!-- orchestrator-codex:what -->
`orchestrator-codex` là cùng mô hình điều phối đó trên công cụ gốc của Codex, không cần Orca. Worker viết code và mọi worker chạy kiểm tra là các phiên `codex exec` chạy nền, được nâng quyền, mỗi phiên trong một worktree do coordinator tạo đúng tại commit gốc. Các trợ lý chỉ đọc (nghiên cứu, chuyên gia) là con `spawn_agent`. Bản ghi lần chạy nằm trong `~/.orchestrator-codex/runs/`. Reviewer ngoài là `claude -p --safe-mode` bị giới hạn chỉ dùng công cụ đọc: hook của dự án và người dùng bị bỏ qua, nhưng hook của chính sách quản trị vẫn chạy. Skill không có advisor (log ghi `orchestrator-codex has no advisor`): nó tự quyết các quyết định Hard một mình; người phản biện kế hoạch và các reviewer ngoài vẫn là lớp kiểm tra độc lập.

### Thiết lập `orchestrator-codex`

<!-- orchestrator-codex:setup -->
- **Coordinator:** Codex tương tác trên Windows hoặc macOS, khởi động từ repo của bạn bằng `codex --add-dir ~/.orchestrator-codex/runs` để coordinator ghi được bản ghi lần chạy.
- **Kiểm tra lúc khởi đầu:** trước mọi việc, skill chạy thử một lần khởi động nâng quyền thật (một `codex exec` không làm gì trong worktree tạm) và dừng nếu bị từ chối hoặc lỗi.
- **Phê duyệt:** mỗi lệnh nâng quyền là một lần hỏi phê duyệt, khoảng 10-20 lần cho một lần chạy chuẩn, cộng một lần `mkdir` cho mỗi worktree, không có quy tắc dùng lại.
- **Reviewer ngoài (tùy chọn):** CLI `claude`, đã cài và đăng nhập.
- **Model:** `~/.orchestrator-codex/roster.json` chứa model id theo agent và bậc; coordinator chỉ đọc, không bao giờ ghi. Khi không có bậc nào, log ghi `model: inherit (no roster tiers)`. Mọi lần khởi chạy Codex đều truyền một model id tường minh từ roster (hoặc từ cache model của Codex): id của bậc đó, nếu không có thì id của bậc được phép gần nhất, không bao giờ là model frontier của Codex và không bao giờ phó mặc cho model mặc định của Codex; khi không có id nào được phép, vai trò đó thất bại (quyết định Hard). Worker `claude` bên ngoài chạy trên model mặc định của Claude khi bậc của nó không có id.
- **Bậc và effort:** skill không bao giờ dùng bậc frontier của Codex. Worker Codex chạy ở mức `medium`, bậc cheap của Codex ở mức `high`. Người phản biện kế hoạch (`claude -p`) dùng bậc smart của Claude ở mức `high`.

### Bắt đầu nhanh với `orchestrator-codex`

<!-- orchestrator-codex:quickstart -->
**1. Cài các skill của repo này** bằng `install.sh` / `install.ps1`. Tùy chọn: cài Claude CLI và đăng nhập để `claude --version` chạy được.

**2. Khởi động Codex từ repo của bạn** với thư mục runs ghi được:

```bash
codex --add-dir ~/.orchestrator-codex/runs
```

Trên Windows PowerShell, nơi `~` không được mở rộng:

```powershell
codex --add-dir $env:USERPROFILE\.orchestrator-codex\runs
```

**3. Chạy skill**, bằng ngôn ngữ nào cũng được, và phê duyệt từng lệnh nâng quyền khi được hỏi:

> /orchestrator-codex thêm giới hạn tần suất cho API công khai

Sau sự cố hoặc khi mở phiên mới: `/orchestrator-codex resume`.

**Kết quả:** một nhánh kết quả làm trong worktree do coordinator tạo, báo cáo bằng ngôn ngữ của bạn kèm bằng chứng tại một commit SHA, và bản ghi lần chạy trong `~/.orchestrator-codex/runs/`. Sau khi review cuối kết thúc, coordinator gỡ các worktree của lead và integrator bằng `git worktree remove` thường (nâng quyền, không bao giờ `--force`); worktree còn thay đổi chưa commit được giữ lại và liệt kê trong báo cáo kèm lệnh gỡ, các nhánh vẫn còn. Push, PR và merge chờ bạn đồng ý.

### Dự phòng của `orchestrator-codex`

<!-- orchestrator-codex:fallback -->
Khi thiếu Claude CLI, bị từ chối, lỗi sau một lần khởi động lại, hoặc không giới hạn được về công cụ chỉ đọc, một reviewer Codex mới trong worktree tách rời đảm nhận lớp review đó. Log và báo cáo ghi đây là độ bao phủ giảm, `reduced coverage: same-vendor review` kèm lý do, không bao giờ tính là review chéo hãng. Skill không bao giờ chạy reviewer không bị giới hạn.

### Xử lý lỗi `orchestrator-codex`

<!-- orchestrator-codex:troubleshooting -->
| Triệu chứng | Cách xử lý |
|---|---|
| Skill dừng lúc khởi đầu, yêu cầu khởi động lại Codex | Bước thử ghi bản ghi lần chạy thất bại. Khởi động lại Codex từ repo bằng `codex --add-dir ~/.orchestrator-codex/runs`. |
| Skill dừng ở lần khởi động thử | Lần khởi động nâng quyền thử bị từ chối hoặc lỗi. Hãy phê duyệt, hoặc kiểm tra `codex exec` chạy được trong shell. |
| Quá nhiều lần hỏi phê duyệt | Bình thường: mỗi lệnh nâng quyền một lần, khoảng 10-20 lần cho một lần chạy chuẩn, cộng một lần `mkdir` cho mỗi worktree. |
| Câu hỏi cổng kiểm soát đến muộn | Khi không có `request_user_input_async`, câu hỏi chờ đến khi các worker chạy nền dừng hẳn. |
| Worker chạy trên model bạn không ngờ | Worker Codex không bao giờ chạy trên model mặc định: vai trò không có id Codex nào được phép sẽ dừng (quyết định Hard). Thêm id vào `~/.orchestrator-codex/roster.json`. `model: inherit (no roster tiers)` trong log chỉ áp dụng cho worker `claude -p` bên ngoài, khi đó chúng chạy trên model mặc định của Claude. |

### Rủi ro đã biết: `orchestrator-claude` và `orchestrator-codex`

<!-- risk:approval-prompts -->
**Hỏi phê duyệt (`orchestrator-codex`).** Mỗi lệnh nâng quyền (tạo worktree, khởi động worker, resume, review ngoài, chạy kiểm tra) là một lần hỏi phê duyệt, khoảng 10-20 lần cho một lần chạy chuẩn, cộng một lần `mkdir` cho mỗi worktree. Skill không đưa ra quy tắc dùng lại, nên bạn duyệt từng lệnh.

<!-- risk:add-dir -->
**Bắt buộc khởi động lại (`orchestrator-codex`).** Khởi động Codex bằng `codex --add-dir ~/.orchestrator-codex/runs`. Thiếu nó thì bước thử ghi bản ghi lần chạy thất bại và skill dừng; nó không bao giờ ghi bản ghi ở chỗ khác.

<!-- risk:gate-timing -->
**Thời điểm hỏi ở cổng kiểm soát (`orchestrator-codex`).** Khi không có `request_user_input_async`, câu hỏi cổng kiểm soát chờ đến khi các worker chạy nền dừng hẳn, thay vì đến ngay với bạn như ở `orchestrator-orca`.

<!-- risk:writer-path-unverified -->
**Đường chạy của worker viết code chưa kiểm chứng thực tế (`orchestrator-codex`).** Việc khởi động worker `codex exec` nâng quyền từ một coordinator Codex tương tác chưa từng chạy thật; mọi báo cáo cuối đều ghi điểm này là chưa kiểm chứng.

<!-- risk:runs-dir-writable -->
**Con được spawn ghi được thư mục runs (`orchestrator-codex`).** `--add-dir` chỉ mở `~/.orchestrator-codex/runs`, nên worktree của worker nằm ngoài vùng coordinator ghi được, nhưng chính thư mục runs (brief, báo cáo, trạng thái) thì các con `spawn_agent` của coordinator ghi được.

<!-- risk:not-run-live -->
**Chưa skill nào chạy thật với vai trò coordinator.** `orchestrator-claude` và `orchestrator-codex` mới được kiểm tra bằng kịch bản trên giấy và `check.sh`. Hãy chờ gặp lỗi ở lần chạy thật đầu tiên.

## Yêu cầu

| Skill | Cần có |
|---|---|
| `orchestrator-orca` | Orca (ứng dụng desktop và CLI) cùng một hoặc nhiều agent mà Orca khởi động được; các skill Superpowers. Tùy chọn: `grilling`, `domain-modeling`, `ask-chatgpt` |
| `ask-chatgpt` | **macOS:** Orca CLI (`orca computer`), Xcode command line tools, ứng dụng ChatGPT hoặc Safari. **Windows:** Python 3, PowerShell có sẵn, ứng dụng ChatGPT hoặc Chrome/Edge |
| `orchestrator-claude` | Claude Code. Tùy chọn: Codex CLI (`codex`) để review ngoài và phản biện kế hoạch |
| `orchestrator-codex` | Codex CLI, khởi động bằng `codex --add-dir ~/.orchestrator-codex/runs`. Tùy chọn: Claude CLI (`claude`) để review ngoài |

Một agent là đủ để làm việc. Review ngoài chỉ chạy trên Claude hoặc Codex, ở hãng không viết code. Với `orchestrator-orca`, thiếu agent đó thì bước review bị bỏ qua và báo cáo nói rõ; `orchestrator-claude` và `orchestrator-codex` thì chuyển sang reviewer cùng hãng và ghi là độ bao phủ giảm. Hướng dẫn thiết lập chi tiết, chọn model theo bậc và xử lý lỗi nằm trong [README tiếng Anh](README.md#how-orchestrator-orca-works).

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
