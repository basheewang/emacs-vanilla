# Vanilla Emacs 配置(从 Doom 迁移)

基于 **elpaca** 的原生 Emacs 配置,忠实翻译自原 Doom 配置(NO evil-mode)。
独立目录 `~/.config/emacs-vanilla/`,与现有 Doom(`~/.config/emacs`)**并存**,零风险回滚。

## 目录结构

```
~/.config/emacs-vanilla/
├── early-init.el         # GC/UI 抬升等早期设置
├── init.el               # 入口:按序 require 各模块 + 收敛 GC + 载 custom.el
├── custom.el             # Custom 变量(M-x customize 会写这里)
├── lisp/
│   ├── init-core.el      # elpaca 引导 + 基础 defaults + 窗口几何记忆
│   ├── init-ui.el        # 主题(whiteboard)/字体/CJK/modeline/dashboard
│   ├── init-completion.el# vertico/consult/company 等补全栈
│   ├── init-editing.el   # 键位/yasnippet/electric-pair/flyspell 等
│   ├── init-nav.el       # project/dirvish/ibuffer/which-key/avy/popper
│   ├── init-vc.el        # magit + diff-hl
│   ├── init-lsp.el       # eglot + company / flymake / treesit / apheleia
│   ├── init-org.el       # org 全家桶
│   ├── init-latex.el     # AUCTeX/cdlatex/math-delimiters
│   ├── init-langs.el     # ESS/maxima/wolfram/csv/markdown/pandoc
│   ├── init-chinese.el   # rime/pyim/简繁转换/农历
│   └── init-tools.el     # 词典/翻译/PDF/终端(vterm+ghostel)/AI/SVG 标签
└── var/  etc/            # no-littering 收纳的状态/数据(自动生成)
```

## 首次启动

```bash
# 1. 用 vanilla 目录启动(不动 Doom)
emacs --init-directory=~/.config/emacs-vanilla
# 或后台 daemon:
emacs --init-directory=~/.config/emacs-vanilla --daemon=vanilla
emacsclient -s vanilla -c
```

> Emacs 29+ 支持 `--init-directory`。首启 elpaca 会克隆并编译所有包,VM 上较慢,耐心等
> `*elpaca-log*` 跑完;个别包报错用 `M-x elpaca-log` 看详情、`M-x elpaca-try` 重试。

## 资源文件归位(需手工拷贝)

以下是**数据文件**(不是代码),配置里已把路径指向 `~/.config/emacs-vanilla/`,
需从 Doom 目录拷过来。逐条按需执行(源文件不存在就跳过):

```bash
VD=~/.config/doom          # 源:Doom 目录
VV=~/.config/emacs-vanilla # 目标:vanilla 目录

# 英文词典:company-ispell 候选 + ispell-alternate-dictionary(init-completion / init-editing)
[ -f "$VD/english-words.txt" ] && cp "$VD/english-words.txt" "$VV/"

# 个人拼写词典:flyspell 加词存这里(init-editing)
[ -f "$VD/.ispell_personal" ] && cp "$VD/.ispell_personal" "$VV/"

# 你自己的 yasnippet 片段(init-editing;yasnippet-snippets 社区集另由包提供)
[ -d "$VD/snippets" ] && cp -r "$VD/snippets" "$VV/"

# pandoc-mode 默认设置目录(init-langs;没自定义过可跳过)
[ -d "$VD/pandoc" ] && cp -r "$VD/pandoc" "$VV/"
```

**RIME 输入法数据**:`init-chinese.el` 里 `rime-user-data-dir` 目前**仍指向 Doom 的**
`~/.config/emacs/.local/cache/rime/`,复用你现成的方案/词库,**无需拷贝**。
若想让 vanilla 完全独立,改该变量为 `~/.config/emacs-vanilla/rime/` 并把 schema/userdb 拷过去。

**自动生成、无需拷贝**:`.frame-geometry`(窗口几何,退出时自写)、`var/`、`etc/`。

## 外部系统依赖(按需装,不装的功能不影响其余)

| 功能 | VM 依赖(pacman) |
|------|------------------|
| rime 输入法 | `librime gcc make` |
| 简繁转换 chinese-conv | `opencc` |
| AUCTeX/LaTeX/imaxima | `texlive-*` `base-devel` `texinfo`;imaxima 另需 `maxima` |
| pdf-tools | `poppler-glib` `base-devel`(首次编译 epdfinfo) |
| vterm | `cmake` `libvterm` `base-devel`(首次编译模块) |
| ghostel | 无需编译(预编译原生模块首用时自动下载);Emacs ≥28.1 |
| copilot | `nodejs` |
| sdcv 词典 | `sdcv` + StarDict 词库(`~/.local/share/stardict/dic`) |
| AI(gptel/chatgpt-shell/agent-shell) | `curl` + 对应 API key 环境变量 |

## 烟测清单(GUI 里逐项过)

- [ ] 启动无红色 `*Warnings*`(`M-x view-echo-area-messages` 复查)
- [ ] 主题/字体/CJK 正常,dashboard 数字键 1-0 直达
- [ ] `C-x C-f` vertico 补全、`M-s r` consult-ripgrep、company 弹候选
- [ ] `C-`` 开合弹窗:`M-x list-packages` / 编译窗 / `*Help*` 走 popper 底部弹窗
- [ ] R:`M-x R` 控制台**靠左 0.38 侧窗**;`_` 出 `<-`、`C-c .` 出 `%>%`
- [ ] magit `C-x g`、diff-hl 边栏、eglot 起 LSP、flymake 诊断
- [ ] org 打开正常、LaTeX `C-c C-c` 编译、`$` 触发 math-delimiters
- [ ] `C-\` 唤起 rime 输中文;`M-x pyim` 备用
- [ ] `M-x vterm` / `M-x ghostel` 各起一个终端
- [ ] `M-x calendar` 显示农历/周数/周末着色

## 回滚(零风险)

vanilla 与 Doom 完全独立,回滚**不需要删除任何东西**:

- 日常继续用 Doom:直接 `emacs`(读 `~/.config/emacs`),vanilla 目录不参与。
- 想彻底移除 vanilla:`rm -rf ~/.config/emacs-vanilla`,对 Doom 毫无影响。
- 想反过来把 vanilla 设为默认:见下方"切换默认"。

### 切换默认(可选)

Emacs 默认读 `~/.config/emacs`。若确认 vanilla 稳定、想设为默认,两种做法:

```bash
# 做法 A(推荐,可逆):给 vanilla 建个启动别名/脚本,Doom 保持原位
alias evan='emacs --init-directory=~/.config/emacs-vanilla'

# 做法 B(改默认):先把 Doom 让位,再软链 vanilla 到默认路径
mv ~/.config/emacs ~/.config/emacs-doom
ln -s ~/.config/emacs-vanilla ~/.config/emacs
# 回退:rm ~/.config/emacs && mv ~/.config/emacs-doom ~/.config/emacs
```
