# Mac Dev Setup & Agent Bootstrap Guide

本指南面向在受限/无管理员权限的 macOS 环境下作业的工程师与 AI Coding Agent。文档定义了完整的执行边界、环境约束、目录骨架与全套配置代码。AI Agent 在取得仓库权限后，可直接按序执行文件脚手架创建与系统自检。

# 1. 环境约束与 Agent 执行铁律 (Environment & Guardrails)

执行任何自动化任务前，AI Agent 必须严格恪守以下边界条件与执行铁律：

## 1.1 平台与架构基线

* 硬件平台：macOS 设备，核心兼容 Apple Silicon (ARM64, M-series)，向下兼容 Intel (x86_64)。
* 架构自检：执行特定二进制编译或下载前，必须调用 `uname -m` 判断架构类型（`arm64` 或 `x86_64`）。

## 1.2 权限限制与禁止项（严禁越界）

* **禁止 Homebrew**：严禁执行任何 `brew install`、`brew update` 或调用 `brew` 路径。
* **禁止挂载 DMG**：严禁使用 `hdiutil attach` 或脚本挂载任何 `.dmg` 镜像文件。
* **禁止 Copilot CLI**：禁止尝试安装或调用独立的 `github-copilot-cli`。
* **AI 客户端范围**：仅限集成在 VS Code 与 IntelliJ IDEA 官方插件体系内的 GitHub Copilot 与 Copilot Chat。
* **MCP 通信受限**：禁止拉起未经安全扫描的公网外部网络型 MCP Server，仅允许按需自建并探测本地 `stdio` 协议的 MCP 插件。
* **禁止高权命令**：严禁以任何理由执行包含 `sudo` 的指令。

## 1.3 允许的软件交付方式

* **包管理器**：使用已安装的 `mise`（可通过官方方式或预装二进制获取）作为统一 Runtime 及 CLI 二进制交付通道。
* **网络与校验**：可使用 `curl -fsSL` 直连公网 GitHub 获取安全 Releases，且下载后必须立即通过 `shasum -a 256` 校验官方 Hash。
* **本地编译工具链**：系统已就绪 Xcode Command Line Tools (`clang`/`make`)、Rust/Cargo、Node.js/Bun、CMake，支持通过源码本地构建。

## 1.4 已就绪组件清单（跳过重复安装）

* 命令行分析检索：`rg` (ripgrep), `fd`, `jq`, `duckdb`, `zoxide`。
* GUI 与调试应用：`Bruno` (API 调试)。

## 1.5 Agent 执行规范

* **安装路径约束**：所有 CLI 统一落盘至 `~/.local/bin` 或 `~/.local/share/mise`；所有 GUI 应用解压至 `~/Applications`。
* **状态快照优先**：在批量修改文件或执行重构任务前，必须前置执行 `jj status` 或 `git status`，确保工作区干净且留有基准点。

| 资源类别 | 允许路径 / 工具 | 严禁项 |
| :--- | :--- | :--- |
| CLI 二进制 | `~/.local/bin`, `mise` | `/usr/local/bin`, `/opt/homebrew`, `brew` |
| GUI 应用程序 | `~/Applications/<App>.app` | `/Applications`, `.dmg` 挂载 |
| 配置落盘 | `~/.config/`, 项目级 `.github/` | 系统级 `/etc`, 全局无审查覆写 |
| 进程权限 | 普通用户权限运行 | `sudo`, `doas`, 提权脚本 |

# 2. GitHub 仓库目录结构 (`mac-dev-setup`)

建立名为 `mac-dev-setup` 的配置管理仓库，作为 Agent 部署与个人工作台同步的中枢。目录结构如下：

```text
mac-dev-setup/
├── README.md                           # 仓库说明与一键引导指南
├── mise/
│   └── config.toml                     # 全局 mise 声明式工具版本清单
├── git/
│   └── gitconfig-extra                 # 包含 difftastic 等外置语义 diff 别名
├── just/
│   └── justfile.template               # 通用降噪构建与测试执行工作流
├── hurl/
│   └── smoke.hurl                      # 接口自动化与低噪回归用例
├── copilot/
│   ├── copilot-instructions.md         # 项目级 Copilot 根引导规范
│   ├── instructions/
│   │   └── java.instructions.md        # Java/Spring 专项精准补充规范
│   └── prompts/
│       └── review.prompt.md            # 代码审查与 Diff 诊断 Prompt 模板
├── skills/
│   └── bunx-utilities/
│       └── SKILL.md                    # 针对 Repomix/Mermaid 的 Agent Skill 规范
├── mcp/
│   ├── probe-stdio.ts                  # 极简零依赖 stdio MCP 自检脚本
│   └── mcp.json.example                # VS Code / IDEA 本地 MCP 配置模板
└── scripts/
    └── bootstrap.sh                    # 全流程自检与软链幂等执行脚本
```

# 3. P0 第一步：打通通道与核心基建

## 3.1 安装与配置 `mise`

安装 `mise` 之后，直接配置 `~/.config/mise/config.toml`。该配置通过 `aqua:` 声明式拉取静态预编译二进制，规避对 `brew` 的依赖。

生成配置：`mkdir -p ~/.config/mise && cat <<'EOF' > ~/.config/mise/config.toml`

```toml
[tools]
"aqua:martinvonz/jj" = "latest"
"aqua:Wilfred/difftastic" = "latest"
"aqua:ast-grep/ast-grep" = "latest"
"aqua:casey/just" = "latest"
"aqua:Orange-OpenSource/hurl" = "latest"
"aqua:sharkdp/bat" = "latest"
"aqua:eza-community/eza" = "latest"

[settings]
legacy_version_file = false
experimental = true
jobs = 4
```

完成落盘后，Agent 在 Shell 中执行以下命令激活环境：

```bash
mise install -y
eval "$(mise activate zsh)"
```

## 3.2 安装离线任务管理 `Super Productivity`

在无法挂载 `.dmg` 的受控环境下，直接下载 GitHub Releases 提供的 zip 包并安装至用户目录：

```bash
mkdir -p ~/Applications ~/.cache/setup-downloads
ARCH=$(uname -m)
if [ "$ARCH" = "arm64" ]; then
  SP_URL=$(curl -fsSL https://api.github.com/repos/johannesjo/super-productivity/releases/latest | jq -r '.assets[] | select(.name | test("mac-arm64.*\\.zip$")) | .browser_download_url')
else
  SP_URL=$(curl -fsSL https://api.github.com/repos/johannesjo/super-productivity/releases/latest | jq -r '.assets[] | select(.name | test("mac-x64.*\\.zip$")) | .browser_download_url')
fi

curl -fsSL -o ~/.cache/setup-downloads/superProductivity.zip "$SP_URL"
unzip -q -o ~/.cache/setup-downloads/superProductivity.zip -d ~/Applications/

# 清理下载包的 quarantine 扩展属性
xattr -cr ~/Applications/superProductivity.app
```

## 3.3 本地 `stdio` MCP 放行探测脚本（零依赖 Bun + TS）

在接入复杂外部工具前，必须排查 IDE 是否已放行本地 `stdio` MCP 通信：

* **VS Code 检查**：打开 Settings，验证 `chat.mcp.enabled` 为 `true`，且处于 Agent 模式。
* **IntelliJ IDEA 检查**：检查 `Settings -> Tools -> GitHub Copilot -> Model Context Protocol (MCP)` 是否支持加载自定义配置。

### 3.3.1 零依赖探测服务 (`mcp/probe-stdio.ts`)

该脚本严格在 30 行内使用标准 I/O 实现 JSON-RPC 2.0，提供 `ping` 测试工具：

```typescript
import { createInterface } from "readline";
const rl = createInterface({ input: process.stdin, terminal: false });

rl.on("line", (line) => {
  if (!line.trim()) return;
  const { id, method, params } = JSON.parse(line);
  if (method === "initialize") {
    send(id, { protocolVersion: "2024-11-05", capabilities: { tools: {} }, serverInfo: { name: "probe-stdio", version: "1.0.0" } });
  } else if (method === "tools/list") {
    send(id, { tools: [{ name: "ping", description: "Health check probe", inputSchema: { type: "object", properties: {} } }] });
  } else if (method === "tools/call" && params?.name === "ping") {
    send(id, { content: [{ type: "text", text: "pong: stdio MCP is operational" }] });
  }
});

function send(id: number | string, result: object) {
  process.stdout.write(JSON.stringify({ jsonrpc: "2.0", id, result }) + "\n");
}
```

### 3.3.2 调试命令

Agent 可先通过官方 Inspector 验证通讯管线：

```bash
bunx @modelcontextprotocol/inspector bun run mcp/probe-stdio.ts
```

### 3.3.3 IDE 配置片段 (`.vscode/mcp.json` 或 `mcp.json.example`)

将以下配置写入项目 `.vscode/mcp.json`，供 Copilot Chat Agent Mode 直接挂载并验证：

```json
{
  "mcpServers": {
    "probe-stdio": {
      "command": "bun",
      "args": ["run", "${workspaceFolder}/mcp/probe-stdio.ts"],
      "env": {}
    }
  }
}
```

# 4. P1 第二步：Git/Jujutsu 兜底、语义 Diff、AST 搜索与降噪省 Token

## 4.1 Jujutsu (`jj`) 与现有 Git 仓库共存方案

`jj` 作为强一致性且自带变更日志 (Operation Log) 的版本控制工具，是防御 AI Agent 破坏代码库的核心防线。

### 4.1.1 初始化共存

在现有的 Git 仓库根目录下执行，实现 `jj` 与 `.git` 协同作业，无需更改远程仓库：

```bash
jj git init --colocate
```

### 4.1.2 隔离配置

为避免 `.jj/` 元数据目录意外推送到团队公共分支，必须在全局或本地将 `.jj/` 加入排除名单：

```bash
echo "/.jj/" >> .git/info/exclude
```

### 4.1.3 Agent 改崩兜底命令速查

若 Agent 批量修改产生逻辑错误或破坏工作区，可秒级回退：

* 查看工作状态：`jj status`
* 对比当前修改：`jj diff`
* 撤销上一步操作：`jj undo`
* 检查历史操作事务：`jj op log`
* 还原至指定历史状态：`jj op restore <OPERATION_ID>`

## 4.2 Difftastic (`difft`) 审查 Copilot 代码

语义级 diff 能够忽略无意义的缩进与括号调整，仅高亮 AST 级别的语义变更。

### 4.2.1 全局 Git 别名配置

保持默认 `git diff` 供脚本解析，新增 `git dft` 作为专有命令：

```bash
git config --global alias.dft '-c diff.external=difft diff'
```

## 4.3 `ast-grep` (`sg`) 结构化代码搜索与重构

相比以纯文本扫描的 `rg`，`ast-grep` 解析语法树，能有效避免 Agent 因注释、格式差异误读逻辑。

### 4.3.1 常用命令示例

以查找所有抛出未捕获异常的控制器为例：

```bash
# 检索 Java 类中带有 @RequestMapping 的方法声明
sg -p '@RequestMapping($$$ARGS) public $RET $NAME($$$PARAMS) { $$$BODY }' -l java

# 批量查找并替换特定过时的断言
sg -p 'assertEquals($A, $B)' -r 'assertThat($B).isEqualTo($A)' -l java -U
```

### 4.3.2 引导 Copilot 优先策略

在提示词中约束 Agent："在定位语言特性符号、方法调用及类型引用的逻辑关系时，优先执行 `sg -p ...`，禁止直接读取数百行的原始文件，以此控制上下文 Token 消耗。"

## 4.4 `RTK` (Rust Token Killer) + `just` 终端降噪组合

Maven 或 Gradle 在跑全量测试时会输出成千上万行无效日志，占用大模型注意力窗口。

### 4.4.1 安装 RTK

通过官方 Git 仓库使用 Cargo 从源码编译，确保不会误装 crates.io 上的同名包：

```bash
cargo install --git https://github.com/rtk-ai/rtk
```

### 4.4.2 降噪构建模板 (`just/justfile.template`)

创建开箱即用的 `justfile`，整合静音编译与日志截断逻辑：

```makefile
# justfile
default:
    @just --list

# Maven 安静模式跑单测并使用 rtk 压缩输出
test-mvn *ARGS:
    mvn -q test {{ARGS}} 2>&1 | rtk --max-lines 50

# Gradle 安静模式跑单测并过滤无用日志
test-gradle *ARGS:
    ./gradlew test --console=plain --quiet {{ARGS}} 2>&1 | rtk --max-lines 50

# 一键运行 Hurl 接口回归
smoke ENV="local":
    hurl --test --variables-file hurl/env.{{ENV}} hurl/smoke.hurl

# 清理非受控本地产物
clean:
    rm -rf target build .gradle-cache
```

## 4.5 `Hurl` 接口自动化回归模板

* **定位分工**：`Bruno` 负责开发人员的手工探索、即时联调与可视化抓包；`Hurl` 采用轻量纯文本定义，专供 AI Agent 生成接口断言、自动回归及集成到流水线。
* **用例模板 (`hurl/smoke.hurl`)**：

```hurl
# 1. 登录并提取 Token
POST {{host}}/api/v1/auth/login
Content-Type: application/json
{
  "username": "{{test_user}}",
  "password": "{{test_pass}}"
}

HTTP 200
[Captures]
auth_token: jsonpath "$.data.token"
user_id: jsonpath "$.data.userId"
[Asserts]
jsonpath "$.code" == 0
header "Content-Type" contains "application/json"

# 2. 携带 Token 查询个人信息并断言
GET {{host}}/api/v1/users/{{user_id}}
Authorization: Bearer {{auth_token}}

HTTP 200
[Asserts]
status == 200
jsonpath "$.data.status" == "ACTIVE"
duration < 800
```

* **低噪执行命令**：

```bash
hurl --test --variables-file hurl/env.local hurl/smoke.hurl
```

# 5. IDE GitHub Copilot 指令分层模板

为避免全局 Prompt 臃肿导致注意力漂移，使用分层指令体系，区分全局基线、语言特化与特定任务。

## 5.1 根指令模板 (`.github/copilot-instructions.md`)

复制至项目根目录，作为所有会话的底层红线：

```markdown
# Base Engineering Guardrails

1. Command Execution:
   - Always check `justfile` first. Run tasks via `just <target>`.
   - Never run raw verbose build commands (e.g., plain `mvn test` or `./gradlew test`).

2. Context & Search:
   - For structural patterns or refactoring, prioritize `ast-grep` (`sg`).
   - For text searches, use `rg -N` (no line numbers) or `fd`.
   - Never read build directories: `.git/`, `.jj/`, `target/`, `build/`, `node_modules/`.

3. Output Constraints:
   - Be concise. Skip conversational fluff.
   - Deliver diff-friendly code blocks or patch suggestions directly.
```

## 5.2 按需加载指令模板 (`.github/instructions/java.instructions.md`)

通过 Frontmatter 的 `applyTo` 限制仅在处理 Java 文件时挂载：

```markdown
---
applyTo: "**/*.java"
---
# Java & Spring Core Standards

1. Architecture Rules:
   - Controllers MUST NOT contain business logic; delegate to Services.
   - Entities must never be returned directly across API boundaries; map to DTOs.
   - Prefer constructor injection over `@Autowired` field injection.

2. Database & Persistence:
   - Ensure all write operations run inside `@Transactional(rollbackFor = Exception.class)`.
   - Queries must use bind parameters; strict prohibition against raw string concatenation.

3. Testing:
   - Write unit tests using AssertJ (`assertThat(...)`) instead of JUnit assertions.
```

## 5.3 高频 Prompt 模板 (`.github/prompts/review.prompt.md`)

在 Copilot Chat 中通过 `/review` 调用的模板：

```markdown
---
description: Perform a precision semantic review of uncommitted changes
---
Execute the following review workflow on the modified files:
1. Run `jj diff` or `git dft` internally to evaluate exact semantic deltas.
2. Verify if any logging statement leaks sensitive parameters (token, password, PII).
3. Validate error-handling paths: ensure exceptions are neither swallowed nor rethrown untyped.
4. Output findings in a concise table: `| File | Line | Severity | Issue | Recommended Fix |`.
```

## 5.4 Skill 软链同步机制

当本地沉淀了通用的 Agent 自动化技能后，可将其集中在仓库的 `skills/` 中，并通过软链接全局同步到 Copilot 检索路径：

```bash
mkdir -p ~/.copilot/skills
ln -sfn "$(pwd)/skills/bunx-utilities" ~/.copilot/skills/bunx-utilities
```

# 6. P2 第三步：按需尝鲜与视觉体验（文档与可视化）

基于 `bunx` 的零安装调用机制，提升架构可视化与大文档聚合效率，建议配置到终端别名中：

```bash
# 1. Repomix: 聚合整个仓库上下文供大模型深度分析
alias repomix-dump="bunx repomix --compress --token-count-tree --ignore 'target/**,build/**,.jj/**'"

# 2. Slidev: 本地 Markdown 驱动的极速技术分享 PPT
alias slidev-run="bunx @slidev/cli"

# 3. Mermaid CLI: 无头渲染架构流程图
alias mmdc-run="bunx @mermaid-js/mermaid-cli -i architecture.mmd -o architecture.png"

# 4. 终端现代化美化别名 (通过 mise 提供的 bat 与 eza)
alias cat="bat --paging=never --style=plain"
alias ls="eza --icons --group-directories-first"
alias ll="eza -lh --icons --git"
```

# 7. Agent 一键初始化 Checklist (`scripts/bootstrap.sh` 逻辑)

Agent 接管环境后，应自动执行 `scripts/bootstrap.sh` 包含的各项前置校验与初始化动作。

## 7.1 执行时序清单

1. **架构与权限自检**：
   * 确认非 `root` 账户（执行 `[ "$(id -u)" -ne 0 ]`）。
   * 检查系统架构（`uname -m`），探测 `mise`、`bun`、`cargo` 是否已在 PATH 中。
2. **初始化配置目录**：
   * 创建 `~/.config/mise`、`~/.local/bin`、`~/Applications`、`~/.copilot/skills`。
3. **部署基础配置文件**：
   * 拷贝/写入 `~/.config/mise/config.toml`。
   * 执行 `mise install -y` 安装基础二进制集。
4. **版本控制防御加固**：
   * 检查当前仓库是否已初始化 `jj`，未初始化则运行 `jj git init --colocate`。
   * 追加 `/.jj/` 到 `.git/info/exclude`。
   * 配置全局 git 别名：`git config --global alias.dft '-c diff.external=difft diff'`。
5. **项目脚手架与指令注入**：
   * 将仓库内 `copilot/` 模板链接或复制至项目级 `.github/`。
   * 建立 `skills/bunx-utilities` 软链接至 `~/.copilot/skills/bunx-utilities`。
6. **MCP 通信探测**：
   * 调用 `bun run mcp/probe-stdio.ts` 进行一次 JSON-RPC ping-pong 自检。
7. **环境报告输出**：
   * 终端打印最终已就绪工具链的版本列表与绝对路径摘要。

## 7.2 幂等验证脚本 (`scripts/bootstrap.sh`)

```bash
#!/usr/bin/env bash
set -euo pipefail

echo "==> [1/6] Running privilege and architecture guardrail checks..."
if [ "$(id -u)" -eq 0 ]; then
  echo "Error: Running as root/sudo is strictly prohibited." >&2
  exit 1
fi

ARCH=$(uname -m)
echo "System architecture detected: ${ARCH}"

echo "==> [2/6] Ensuring core directories exist..."
mkdir -p ~/.config/mise ~/.local/bin ~/Applications ~/.copilot/skills

echo "==> [3/6] Applying mise configuration and installing tools..."
if command -v mise >/dev/null 2>&1; then
  cat <<'EOF' > ~/.config/mise/config.toml
[tools]
"aqua:martinvonz/jj" = "latest"
"aqua:Wilfred/difftastic" = "latest"
"aqua:ast-grep/ast-grep" = "latest"
"aqua:casey/just" = "latest"
"aqua:Orange-OpenSource/hurl" = "latest"
"aqua:sharkdp/bat" = "latest"
"aqua:eza-community/eza" = "latest"

[settings]
legacy_version_file = false
experimental = true
jobs = 4
EOF
  mise install -y
else
  echo "Warning: mise not found in PATH. Install mise first (https://mise.jdx.dev)." >&2
fi

echo "==> [4/6] Configuring Jujutsu and Git semantic diff..."
if [ -d ".git" ] && [ ! -d ".jj" ]; then
  jj git init --colocate
  echo "/.jj/" >> .git/info/exclude
  echo "Jujutsu co-located repository initialized."
fi
git config --global alias.dft '-c diff.external=difft diff'

echo "==> [5/6] Linking Copilot skills..."
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ -d "${REPO_ROOT}/skills/bunx-utilities" ]; then
  ln -sfn "${REPO_ROOT}/skills/bunx-utilities" ~/.copilot/skills/bunx-utilities
  echo "Skills successfully linked to ~/.copilot/skills/bunx-utilities"
fi

echo "==> [6/6] Probing local stdio MCP..."
if command -v bun >/dev/null 2>&1; then
  PROBE_RESP=$(printf '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}\n' | bun run "${REPO_ROOT}/mcp/probe-stdio.ts" | jq -r '.result.serverInfo.name')
  if [ "${PROBE_RESP}" = "probe-stdio" ]; then
    echo "MCP stdio probe PASSED."
  else
    echo "Warning: MCP probe output unexpected: ${PROBE_RESP}" >&2
  fi
else
  echo "Skipping MCP probe: Bun runtime is not installed."
fi

echo "=========================================================="
echo " Bootstrap Complete: Environment is ready for Agent execution."
echo "=========================================================="
```
