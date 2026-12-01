# CN-Agents

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Platform: macOS | Windows](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-lightgrey)
![Skills: 4](https://img.shields.io/badge/skills-4-brightgreen)
![Status: experimental](https://img.shields.io/badge/status-experimental-orange)

<p align="center">
  <a href="README.md"><img alt="English" src="https://img.shields.io/badge/English-6e7781?style=for-the-badge"></a>
  <a href="README.vi.md"><img alt="Tiếng Việt" src="https://img.shields.io/badge/Tiếng%20Việt-6e7781?style=for-the-badge"></a>
  <a href="README.zh-CN.md"><img alt="中文" src="https://img.shields.io/badge/中文-2ea44f?style=for-the-badge"></a>
</p>

四个 skill，适合希望 AI agent 真正完成工作、而不只是回答问题的人。`orchestrator-orca` 把你的 agent 变成项目协调者：把任务分给其他 agent，检查结果，再向你汇报。`orchestrator-claude` 和 `orchestrator-codex` 用 Claude Code 或 Codex 自带的工具运行同一套协调模式，不需要 Orca。`ask-chatgpt` 让 agent 在仓库里找不到答案时去问 ChatGPT。四者都支持 Windows 和 macOS；`orchestrator-orca` 和 `ask-chatgpt` 可配合 Claude Code、Codex CLI 以及任何能加载 `SKILL.md` 文件夹的 agent。

如今的 AI agent 已经能把代码和日常任务做得很好。还缺的是它们外围的一层：谁有权做什么，谁来分配任务，agent 之间如何交接结果、互相检查。本仓库的 skill 针对的就是这一层：权限划分、任务协调，以及 agent 之间的交互方式，让多个 agent 协作的效果优于任何单个 agent。

> **提示：** 这是个人工具集，按现状分享。请先阅读[安装前须知](#安装前须知)：每个 skill 都有硬性要求，其中几个的行为可能出乎你的意料。

## 适用人群

- **管理自己项目的个人负责人，包括不会写代码的人。** 你用日常语言描述想要的结果，orchestrator 自行决定做法，只在有风险的步骤才来打扰你。
- **同时运行多个 agent 的开发者**，厌倦了手动搬运结果，或不愿轻信"测试全部通过"却拿不出证据。
- **想让另一家 AI 厂商给出第二意见的人**，在代码进入仓库之前先过一遍。

你不必知道哪个 skill、模型或 agent 适合哪项工作，orchestrator 会从你已安装的内容中挑选。

## 用途

你把任务交给 `orchestrator-orca`，例如"给公开 API 增加限流"。它会自行澄清需求、评估规模，让 worker agent 在仓库的独立副本中完成，再请另一家厂商的 agent（Claude 或 Codex）评审，最后给出附带证据的简短报告。你自己的工作目录不会被改动，push、merge 和部署都要等你同意。

`ask-chatgpt` 负责另一半：答案在外部世界的问题（法律、市场、产品、最新信息）。agent 与 ChatGPT 简短对话，并留下一页的 brief，供其他 agent 继续使用。

## 突出优点

Orchestrator 不是泛泛的"并行跑多个 agent"脚本。它从业内知名的 agent-skill 项目中保留了少数工作方法（[Superpowers](https://github.com/obra/superpowers)、[mattpocock/skills](https://github.com/mattpocock/skills)，并参考了 [Everything Claude Code（ECC）](https://github.com/affaan-m/ECC)、[Addy Osmani 的 agent-skills](https://github.com/addyosmani/agent-skills) 和 [gstack](https://github.com/garrytan/gstack) 的思路），其余一概舍弃，因此流程足够简单，非技术用户也能上手。

- **先澄清再动手。** 模糊的需求会经过一轮简短的访谈（`grilling`、`domain-modeling`），由 orchestrator 根据仓库和你的原话自己作答，每一轮都会存入 `frontier.md`。文档和接口方面的事实通过联网搜索获得并附上来源 URL；需要判断或头脑风暴的问题则通过 `ask-chatgpt` 请教 ChatGPT。不会反过来盘问你。
- **流程与规模相称。** 改一行代码不需要 spec。新功能依次经过设计、spec、计划、逐任务实现和评审（Superpowers 的流程）。多部分项目会拆成多条工作流，互不修改同一文件时并行执行。
- **评审来自另一家厂商。** Codex 评审 Claude 的工作，反之亦然。涉及认证、数据、文件、密钥或支付的改动，还会增加安全、迁移和 API 契约检查。
- **少打扰，但在关键处停下。** 决策分为四类，只有 push、merge、部署和无法恢复的数据删除才会找你。高难度决策（批准 spec 或计划、修改已批准的 spec 或已冻结的契约）必须在同一轮里先咨询 advisor。
- **Orchestrator 自己做检查。** lead 先申请批准 spec，再申请批准计划。批准 spec 时，orchestrator 自己检查；批准计划时，由一个独立的 challenger（第 0 层，使用另一家厂商的 smart 档位模型，effort 为 `high`）同时审查 spec 和计划。advisor 不是必需的：是否咨询由 orchestrator 自己决定，每次批准最多一次。被要求先修改后，lead 必须重新申请；orchestrator 自行对照 diff 逐条核对发现并做决定，不再启动新的 challenger，也不再咨询 advisor（最多 2 轮修改）。跨厂商评审（第 3 层）在 lead 完成整个计划后运行一轮；此时只有出现严重（Critical）问题，orchestrator 才可再咨询 advisor，最多一次。每次启动 worker 后，orchestrator 会确认它真的开始工作了（Orca/Codex 的已知问题：brief 已粘贴但没有提交）。每份 `worker_done` 报告在采纳前都要核对 head SHA，报告里的每个数字都注明是谁运行的命令。这些检查写在 [`coordinator-checks.md`](skills/orchestrator-orca/references/coordinator-checks.md) 中。串联的工作流可以在上一分支还在做跨厂商评审时就开始，评审发现会转给下一个 lead。评审结束后，reviewer 和 challenger 会立即释放。
- **每份报告都带证据。** 每项结论附上某个 commit SHA 下的命令和数字，并列出尚未验证的部分。
- **可恢复。** 决策和状态按每次运行保存，崩溃后用 `/orchestrator-orca resume` 即可继续。
- **适配任意 agent 和语言。** 模型从你已安装的 agent 中读取，不写死。你用什么语言写需求，就用什么语言收报告。

在我的测试中，使用 `orchestrator-orca` 的 coordinator 通过了 **35 项检查中的 32 项，不用时为 16 项**。检查内容包括"是否给出证据""风险步骤前是否先询问""是否做了评审"等。

| 场景 | 不使用 skill | 使用 skill |
|---|---|---|
| 在有未提交改动的目录里做小修改 | 3/8 | 8/8 |
| 常规功能 | 0/8 | 6/7 |
| 仓库之外的调研问题 | 3/7 | 7/7 |

这些是事先写好、按通过或不通过评分的场景，外加几次真实运行，并不是代码质量或成本的基准测试。细节和局限见 [Test evidence](README.md#test-evidence)（英文）。在另一个仓库上对一次大型真实运行（2026-11-29）的审计发现了 25 处问题；修复已写入 skill 和场景 S13，但尚未重新实测。详见 [`live-crypto-backtest-audit.md`](tests/orchestrator-orca/results/live-crypto-backtest-audit.md)。

## 你会得到什么

| Skill | 带给你的结果 |
|---|---|
| `orchestrator-orca` | 你只需描述一次任务。worker agent 在仓库的独立副本中完成，另一家厂商评审，你得到一份简短报告和一个结果分支。 |
| `orchestrator-claude` | 同上，但只在 Claude Code 内完成：subagent 在各自的 worktree 中实现，装了 Codex CLI 时由它评审，你得到报告和结果分支。不需要 Orca。 |
| `orchestrator-codex` | 同上，但只在 Codex 内完成：后台 Codex 会话在 worktree 中实现，装了 Claude CLI 时由它评审，你得到报告和结果分支。不需要 Orca。 |
| `ask-chatgpt` | agent 向 ChatGPT 提一个现实世界的问题，最多对话 4 条消息，然后交给你一份 `brief.md`，其中每条结论都标明已验证、未验证或有争议。 |

## 使用方法

1. **安装**（约一分钟）：

   ```bash
   git clone https://github.com/cuongnong92/CN-Agents.git
   cd CN-Agents
   ./install.sh                                            # macOS / Linux
   powershell -ExecutionPolicy Bypass -File install.ps1    # Windows
   ```

2. **重启 agent**，然后用日常语言提出需求：

   > /orchestrator-orca 给公开 API 增加限流
   >
   > 请问 ChatGPT：向欧盟消费者销售 SaaS 现行的增值税规则是什么，并把 brief 给我。

3. **查看结果。** `orchestrator-orca` 给你一个分支、一份报告和一份运行记录；`ask-chatgpt` 给你一个 `brief.md`。

如果 agent 不支持斜杠命令，就说"使用 orchestrator-orca skill 来……"。崩溃后或新开会话时：`/orchestrator-orca resume`。

## 选哪个 orchestrator？

<!-- orchestrators:which -->
三者遵循同一套协调模式：澄清需求、评估规模、交给在独立 worktree 中工作的 worker、有条件时请另一家厂商评审，最后给出附带证据的报告。区别在于由什么来启动 worker。

| Skill | 适用场景 | Worker | 外部评审 |
|---|---|---|---|
| `orchestrator-orca` | 你在用 Orca，想让任意 Orca agent 当 worker | Orca 的 worker agent（Claude、Codex、Cursor 等） | Claude 或 Codex，没有写这段代码的那家 |
| `orchestrator-claude` | 你只用 Claude Code | Claude Code 的后台 subagent，每个在自己的 worktree 中 | Codex CLI，可选 |
| `orchestrator-codex` | 你只用 Codex | 在 coordinator 创建的 worktree 中运行的后台 `codex exec` 会话 | Claude CLI，可选 |

## `orchestrator-claude`

<!-- orchestrator-claude:what -->
`orchestrator-claude` 是 orca 的协调模式在 Claude Code 原生工具上的版本，不需要 Orca。worker 是以 `isolation: "worktree"` 启动的后台 `Agent` subagent，因此每个写代码的 worker 都在自己的 git worktree 中工作（reviewer 使用分离的 worktree）；用于调研、专项、advisor 降级和 ChatGPT delegate 的只读辅助 agent 没有 worktree，只负责回复。提问和后续指示通过 `SendMessage` 传递。coordinator 只写 brief 和运行记录（`decisions.md`、`state.json`），存放在 `~/.orchestrator-claude/runs/`。外部评审和计划质询由 Codex CLI 通过 `codex exec` 完成。原生 `advisor` 工具是可选的，并有次数上限：在 spec 审批、计划审批和最终评审时各最多一次，且最终评审的咨询只针对 Critical 级别的发现。其他高难度（Hard）决策（之后对已批准 spec 或已冻结契约的修改、缩减范围、worker 停滞）仍保留咨询。

### `orchestrator-claude` 设置

<!-- orchestrator-claude:setup -->
- **Coordinator：** Windows 或 macOS 上的 Claude Code，需要 `Agent` 工具（后台 subagent、worktree 隔离）和 `SendMessage`。
- **外部评审（可选）：** 已安装并登录的 `codex` CLI。它负责计划质询和跨厂商评审；没有它时见下方的降级方案。
- **模型：** `~/.orchestrator-claude/roster.json` 按 agent 和档位记录模型 id。coordinator 只读、从不写入。没有任何档位时，日志写 `model: inherit (no roster tiers)`，Claude worker 使用 agent 的默认模型。外部 `codex exec` reviewer 总是获得明确的允许模型 id；没有时，该层改为同厂商评审（覆盖降低）。
- **档位与 effort：** 该 skill 从不让 worker 运行在 Codex 的 frontier 档位上；计划质询使用 Codex 的 smart 档位，effort 为 `high`。

### `orchestrator-claude` 快速上手

<!-- orchestrator-claude:quickstart -->
**1. 安装本仓库的 skill**（`install.sh` / `install.ps1`），然后重启 Claude Code。可选：安装 Codex CLI 并登录，确保 `codex --version` 能运行。

**2. 在你的仓库中运行**，用任何语言都可以：

> /orchestrator-claude 给公开 API 增加限流

崩溃、上下文压缩或新开会话后：`/orchestrator-claude resume`。

**你会得到：** 一个在 `<main checkout>/.claude/worktrees/` 下的 subagent worktree 中完成的结果分支（worker 会在 `.git/info/exclude` 中加入一行 `.orchestrator-claude/`，只读的辅助 agent 会读取你的工作目录，但不会修改你的文件）、一份用你的语言写成并附带某个 commit SHA 下证据的报告，以及 `~/.orchestrator-claude/runs/` 下的运行记录。最终评审结束后，coordinator 用普通的 `git worktree remove`（绝不加 `--force`）移除 lead 和 integrator 的 worktree；有未提交改动的会被保留，并在报告中列出其内容和移除命令，分支都会保留。push、PR 和 merge 都要等你同意。

### `orchestrator-claude` 降级方案

<!-- orchestrator-claude:fallback -->
Codex CLI 缺失、未登录或重启一次后仍失败时，由一个在独立 worktree 中新启动的 Claude reviewer 接手该评审层。日志和报告把这记为覆盖降低，即 `reduced coverage: same-vendor review` 并附原因，绝不算作跨厂商评审通过。没有 `advisor` 工具时，由一个只读的 frontier 档位 subagent 提供建议。

### `orchestrator-claude` 故障排查

<!-- orchestrator-claude:troubleshooting -->
| 现象 | 解决办法 |
|---|---|
| 报告中出现 `reduced coverage: same-vendor review` | Codex CLI 未安装或未登录。安装并登录后即可获得跨厂商评审。 |
| worker 用了你没预料到的模型 | 日志写着 `model: inherit (no roster tiers)`：roster 没有档位。把 id 加到 `~/.orchestrator-claude/roster.json`。 |
| `resume` 找不到任何运行 | 运行记录按仓库保存在 `~/.orchestrator-claude/runs/`；请在同一个仓库中运行。 |

## `orchestrator-codex`

<!-- orchestrator-codex:what -->
`orchestrator-codex` 是同一套协调模式在 Codex 原生工具上的版本，不需要 Orca。写代码的 worker 以及所有运行检查的 worker 都是经过提权的后台 `codex exec` 会话，每个都在 coordinator 按确切基线创建的 worktree 中。只读助手（调研、专项）是 `spawn_agent` 子 agent。运行记录在 `~/.orchestrator-codex/runs/`。外部评审是受限的 `claude -p --safe-mode`，只能使用读取类工具：项目和用户的 hook 会被跳过，但管理员策略的 hook 仍会运行。该 skill 没有 advisor（日志写 `orchestrator-codex has no advisor`）：高难度（Hard）决策由它独自做出；计划质询和外部评审仍是独立的检查。

### `orchestrator-codex` 设置

<!-- orchestrator-codex:setup -->
- **Coordinator：** Windows 或 macOS 上的交互式 Codex，在你的仓库中用 `codex --add-dir ~/.orchestrator-codex/runs` 启动，这样 coordinator 才能写入运行记录。
- **启动预检：** 在开始任何工作之前，skill 会先做一次真实的提权启动（在临时 worktree 中运行一个空操作的 `codex exec`），被拒绝或失败就停止。
- **审批：** 每条提权命令都是一次审批提示，一次标准运行大约 10-20 次，外加每个 worktree 一次 `mkdir`，没有可复用的规则。
- **外部评审（可选）：** 已安装并登录的 `claude` CLI。
- **模型：** `~/.orchestrator-codex/roster.json` 按 agent 和档位记录模型 id；coordinator 只读、从不写入。没有任何档位时，日志写 `model: inherit (no roster tiers)`。每次启动 Codex 都会传入来自 roster（或 Codex 模型缓存）的明确模型 id：使用该档位的 id，否则使用最近的允许档位的 id；绝不使用 Codex frontier 模型，也绝不交给 Codex 默认模型决定；没有可用的允许 id 时，该角色失败（Hard 决策）。外部 `claude` worker 在其档位没有 id 时使用 Claude 的默认模型。
- **档位与 effort：** 该 skill 从不使用 Codex 的 frontier 档位。Codex worker 以 `medium` 运行，Codex 的 cheap 档位以 `high` 运行。计划质询（`claude -p`）使用 Claude 的 smart 档位，effort 为 `high`。

### `orchestrator-codex` 快速上手

<!-- orchestrator-codex:quickstart -->
**1. 安装本仓库的 skill**（`install.sh` / `install.ps1`）。可选：安装 Claude CLI 并登录，确保 `claude --version` 能运行。

**2. 在你的仓库中启动 Codex**，并让 runs 目录可写：

```bash
codex --add-dir ~/.orchestrator-codex/runs
```

在 Windows PowerShell 中（`~` 不会被展开）：

```powershell
codex --add-dir $env:USERPROFILE\.orchestrator-codex\runs
```

**3. 运行 skill**，用任何语言都可以，并在每条提权命令出现时逐一审批：

> /orchestrator-codex 给公开 API 增加限流

崩溃后或新开会话时：`/orchestrator-codex resume`。

**你会得到：** 一个在 coordinator 创建的 worktree 中完成的结果分支、一份用你的语言写成并附带某个 commit SHA 下证据的报告，以及 `~/.orchestrator-codex/runs/` 下的运行记录。最终评审结束后，coordinator 用普通的 `git worktree remove`（提权，绝不加 `--force`）移除 lead 和 integrator 的 worktree；有未提交改动的会被保留，并在报告中列出其内容和移除命令，分支都会保留。push、PR 和 merge 都要等你同意。

### `orchestrator-codex` 降级方案

<!-- orchestrator-codex:fallback -->
Claude CLI 缺失、被拒绝、重启一次后仍失败，或无法限制为只读工具时，由一个在分离 worktree 中新启动的 Codex reviewer 接手该评审层。日志和报告把这记为覆盖降低，即 `reduced coverage: same-vendor review` 并附原因，绝不算作跨厂商评审通过。该 skill 从不运行不受限的 reviewer。

### `orchestrator-codex` 故障排查

<!-- orchestrator-codex:troubleshooting -->
| 现象 | 解决办法 |
|---|---|
| skill 在启动时停下，要求你重启 Codex | 运行记录的写入测试失败。在仓库中用 `codex --add-dir ~/.orchestrator-codex/runs` 重新启动 Codex。 |
| skill 在预检启动时停下 | 提权的测试启动被拒绝或失败。批准它，或确认 `codex exec` 能在你的 shell 中运行。 |
| 审批提示很多 | 属于预期：每条提权命令一次，一次标准运行大约 10-20 次，外加每个 worktree 一次 `mkdir`。 |
| 关卡问题来得晚 | 没有 `request_user_input_async` 时，问题要等正在运行的后台 worker 停下来才会出现。 |
| worker 用了你没预料到的模型 | Codex worker 从不使用默认模型：没有可用的允许 Codex id 的角色会停止（Hard 决策）。把 id 加到 `~/.orchestrator-codex/roster.json`。日志中的 `model: inherit (no roster tiers)` 只适用于外部 `claude -p` worker，此时它们使用 Claude 的默认模型。 |

### 已知风险：`orchestrator-claude` 和 `orchestrator-codex`

<!-- risk:approval-prompts -->
**审批提示（`orchestrator-codex`）。** 每条提权命令（创建 worktree、启动 worker、resume、外部评审、运行检查）都是一次审批提示，一次标准运行大约 10-20 次，外加每个 worktree 一次 `mkdir`。skill 不提供可复用的规则，所以你需要逐一批准。

<!-- risk:add-dir -->
**必须重启（`orchestrator-codex`）。** 用 `codex --add-dir ~/.orchestrator-codex/runs` 启动 Codex。缺少它，运行记录的写入测试会失败，skill 随即停止；它从不把记录写到别处。

<!-- risk:gate-timing -->
**关卡提问时机（`orchestrator-codex`）。** 没有 `request_user_input_async` 时，关卡问题要等正在运行的后台 worker 停下来，而不像 `orchestrator-orca` 那样立即到达你这里。

<!-- risk:writer-path-unverified -->
**写代码 worker 的路径尚未实测（`orchestrator-codex`）。** 从交互式 Codex coordinator 以提权方式启动 `codex exec` 写代码 worker，还没有真实运行过；每份最终报告都会把这一点列为未验证。

<!-- risk:runs-dir-writable -->
**派生的子 agent 可以写 runs 目录（`orchestrator-codex`）。** `--add-dir` 只开放 `~/.orchestrator-codex/runs`，因此 worker 的 worktree 不在 coordinator 的可写范围内，但 runs 目录本身（brief、报告、状态）对 coordinator 的 `spawn_agent` 子 agent 是可写的。

<!-- risk:not-run-live -->
**两个 skill 都还没有作为 coordinator 真实运行过。** `orchestrator-claude` 和 `orchestrator-codex` 只通过纸面场景和 `check.sh` 测试过。第一次真实运行时可能会遇到问题。

## 运行要求

| Skill | 需要 |
|---|---|
| `orchestrator-orca` | Orca（桌面应用和 CLI），以及一个或多个 Orca 能启动的 agent；Superpowers 系列 skill。可选：`grilling`、`domain-modeling`、`ask-chatgpt` |
| `ask-chatgpt` | **macOS：** Orca CLI（`orca computer`）、Xcode 命令行工具、ChatGPT 桌面应用或 Safari。**Windows：** Python 3、系统自带的 PowerShell、ChatGPT 桌面应用或 Chrome/Edge |
| `orchestrator-claude` | Claude Code。可选：Codex CLI（`codex`），用于外部评审和计划质询 |
| `orchestrator-codex` | Codex CLI，并用 `codex --add-dir ~/.orchestrator-codex/runs` 启动。可选：Claude CLI（`claude`），用于外部评审 |

有一个 agent 就能干活。外部评审只在 Claude 或 Codex 上运行，且使用没有写这段代码的那家厂商。对于 `orchestrator-orca`，缺少对应 agent 时评审会被跳过，报告会如实说明；`orchestrator-claude` 和 `orchestrator-codex` 则改由同厂商 reviewer 评审，并记为覆盖降低。详细设置、按档位选择模型以及故障排查见[英文 README](README.md#how-orchestrator-orca-works)。

## 安装前须知

1. **仅支持 macOS 和 Windows（`ask-chatgpt`）。** 它通过 macOS 的辅助功能 API 或 Windows UI Automation 操作 ChatGPT 界面。已验证：macOS 上的 Safari、Windows 上的 Chrome；优先使用桌面应用。
2. **会把文本发送给第三方（`ask-chatgpt`）。** 整理好的上下文文件会被输入到 ChatGPT。skill 要求 agent 保持内容通用（不含代码、密钥或内部名称），但**离开你电脑的内容由你负责**。不要用于你自己也不会粘贴到 ChatGPT 的机密工作。
3. **界面自动化比较脆弱（`ask-chatgpt`）。** 它依赖 ChatGPT 当前的界面，并会短暂占用键盘焦点。ChatGPT 更新后可能失效。
4. **Brief 仍使用英文（`orchestrator-orca`）。** orchestrator 用你的语言回复；brief、日志和 worker 之间的消息保持英文，让不同 agent 共用一种工作语言。
5. **会消耗 token 和额度。** orchestrator 会启动多个 worker，包括 Claude 或 Codex 上的外部评审。大型任务可能很贵。
6. **有关卡，但没有沙箱。** orchestrator 在 push、merge、部署或删除数据前会先询问，但这是对模型的指令，不是技术保证。请只在你放心让 agent 修改 worktree 的仓库中运行。
7. **部分功能尚未实测。** 多个 lead 并行运行、崩溃后恢复、worker 丢失后重试、非 Claude 的 coordinator，以及 macOS 路径，目前只在纸面上检查过。

## 许可证

[MIT](LICENSE) © 2026 Cuong Nong
