;;; init-tools.el --- 词典/翻译/PDF/AI/终端/SVG 标签等工具 -*- lexical-binding: t; -*-

;; ★★ 本模块外部依赖最多,按需在 VM 上装(不装的功能不影响其余):
;;   pdf-tools : poppler-glib + base-devel(首次编译 epdfinfo)
;;   vterm     : cmake + libvterm + base-devel(首次编译模块)
;;   copilot   : nodejs(copilot language server)
;;   sdcv      : sdcv + StarDict 词典(~/.local/share/stardict/dic)
;;   chatgpt-shell/gptel : curl + 对应 API key 环境变量(DEEPSEEK_API_KEY 等)
;;   agent-shell/claude-code-ide : 对应 CLI/ACP agent(claude 等)
;;   nov       : unzip(EPUB 本质是 zip;pacman -S unzip)

;; ==================== 词典:sdcv(源 config.el:1383-1405 + packages.el:189)====================
;; 键位 C-c d / C-c D 已在 init-editing 登记,这里装包让命令可解析。
(use-package sdcv
  :ensure (:host github :repo "manateelazycat/sdcv")
  :commands (sdcv-search-pointer sdcv-search-pointer+)
  :config
  ;; 源 1387-1392:强制 UTF-8,避免 sdcv 子进程按非 UTF-8 locale 解析中文乱码
  (setenv "LANG" "en_US.UTF-8")
  (setenv "LC_ALL" "en_US.UTF-8")
  (setq default-process-coding-system '(utf-8 . utf-8))
  (add-to-list 'process-coding-system-alist '("sdcv" . (utf-8 . utf-8)))
  ;; 源 1395:StarDict 词典总目录
  (setq sdcv-dictionary-data-dir (expand-file-name "~/.local/share/stardict/dic"))
  ;; 源 1400-1404:sdcv-search-pointer 用的精简词典(一瞥即懂)
  (setq sdcv-dictionary-simple-list
        '("21世纪英汉汉英双向词典"
          "懒虫简明英汉词典")))

;; ==================== 词典:bing-dict(源 packages.el:64;键位 C-c b 见 init-editing)====================
(use-package bing-dict
  :commands (bing-dict-brief))

;; ==================== 翻译:google-translate(源 packages.el:240;键位 C-c y 见 init-editing)====================
;; 源里 after! google-translate 是注释的,无自定义;仅登记命令。
(use-package google-translate
  :ensure (:host github :repo "atykhonov/google-translate")
  :commands (google-translate-at-point google-translate-query-translate))

;; ==================== PDF:pdf-tools + pdffontetc(源 config.el:1517-1529 + packages.el:248)====================
(use-package pdf-tools
  :mode ("\\.pdf\\'" . pdf-view-mode)
  :config
  (pdf-tools-install :no-query))     ; 首次会编译/检测 epdfinfo(需 poppler-glib)

;; pdffontetc:查看 PDF 字体/元数据(源 1517-1528)
(use-package pdffontetc
  :ensure (:host github :repo "emacsomancer/pdffontetc")
  :after pdf-tools
  :config
  (defun pdffontetc-extra-keys ()
    "Set some additional keybindings in PDF-Tools for pdffontetc info functions."
    (local-set-key (kbd "O") #'pdffontetc-display-metadata-org-style)     ; 元数据
    (local-set-key (kbd "T") #'pdffontetc-display-font-information)        ; 字体(F 已被占)
    (local-set-key (kbd "U") #'pdffontetc-display-combined-metadata-and-font-info)) ; 合并
  (add-hook 'pdf-view-mode-hook #'pdffontetc-extra-keys))

;; ==================== 终端:vterm(源 Doom :term 模块,零自定义)====================
;; 裸安装,首次需编译动态模块(cmake + libvterm)。
(use-package vterm
  :commands (vterm vterm-other-window))

;; ==================== 终端:ghostel(libghostty-vt;用户新增,非 Doom 迁移)====================
;; 基于 Ghostty 的 VT 引擎的终端模拟器:真彩色、Kitty 键盘/图形协议、超链接、
;; bash/zsh/fish/nushell shell 集成。原生模块首次使用时自动下载预编译版本
;; (免 cmake 编译,不同于 vterm)。要求 Emacs ≥28.1 + 动态模块支持。
;;
;; :files 必须照搬上游 MELPA recipe——只留 lisp/*.el(曾试过)会漏掉 etc/ 里的
;; terminfo 与原生模块下载所需的 src/vendor/build.zig*,导致 spawn 时模块为 nil、
;; 并告警 "Bundled terminfo not found"。elpaca 的 :defaults 已含 lisp/*.el(会把
;; ghostel.el 平铺上 load-path),这里在其上追加运行期资源目录。
;; 入口:M-x ghostel。默认不绑键(与 vterm 一致,避免抢占 C-x m/compose-mail)。
(use-package ghostel
  :ensure (:host github :repo "dakra/ghostel"
           :files (:defaults "etc" "src" "vendor"
                             "build.zig" "build.zig.zon" "symbols.map"))
  :commands (ghostel)
  :custom
  ;; 模块缺失/过旧一律直接下载预编译版(不 ask)。更新 ghostel 后 ghostel--minimum-module-version
  ;; 可能抬高,旧模块变 stale → 首次开 ghostel 时自动拉匹配版本,等价于自动跑 M-x ghostel-download-module。
  ;; 纯下载(url-retrieve + 原子 rename),不碰 zig、无本机编译。
  (ghostel-module-auto-install 'download)
  ;; 模块存到 elpaca 包树之外的稳定目录(~/.config/emacs-vanilla/ghostel/):elpaca 重建/重装不会
  ;; 删掉正在 mmap 的模块(防损坏),也让更新后 stale 的判定+自动补装稳定工作;旧模块此前未加载,
  ;; 补装后还能原地 module-load、免重启。
  (ghostel-module-directory (expand-file-name "ghostel/" user-emacs-directory))
  :bind (("C-c g" . ghostel)
         :map ghostel-semi-char-mode-map
         ("C-s"  . consult-line)
         ("C-k"  . my/ghostel-send-C-k-and-kill)
         ;; I'm used to go up/down the shell history with M-n/p from eshell
         ;; Simulate this behavior in ghostel by sending C-p and C-n
         ("M-p" . (lambda () (interactive) (ghostel-send-key "p" "ctrl")))
         ("M-n" . (lambda () (interactive) (ghostel-send-key "n" "ctrl")))
         :map project-prefix-map
         ("m" . ghostel-project)
         ("M" . ghostel-project-list-buffers))
  :config
  (defun my/ghostel-send-C-k-and-kill ()
    "Send `C-k' to ghostel.
Like normal Emacs `C-k'.  Kill to end of line and put content in kill-ring."
    (interactive)
    (kill-ring-save (point) (line-end-position))
    (ghostel-send-key "k" "ctrl"))

  (add-to-list 'project-switch-commands '(ghostel-project "Ghostel") t)
  (add-to-list 'project-switch-commands '(ghostel-project-list-buffers "Ghostel buffers") t)
  (add-to-list 'ghostel-eval-cmds '("magit-status-setup-buffer" magit-status-setup-buffer))
  )

;; ==================== Copilot(源 config.el:1532-1545 + packages.el:255)====================
;; 注:copilot 依赖 track-changes ≥1.4,已在 init-core 里提前装好并激活
;; (避免内置 1.2 先被 eglot 等加载而告警),此处直接用即可。
;; 接受 copilot 补全,未命中回落 company。注:M-o 仅在补全浮层显示时于
;; copilot-completion-map 生效,与 init-editing 的 hideshow M-o 前缀不冲突(作用域不同)。
(use-package copilot
  :ensure (:host github :repo "copilot-emacs/copilot.el" :files ("*.el"))
  :hook (prog-mode . copilot-mode)
  :bind (:map copilot-completion-map
              ("M-p" . copilot-accept-completion)
              ("M-o" . copilot-accept-completion-by-word))
  :config
  (add-to-list 'copilot-indentation-alist '(prog-mode 2))
  (add-to-list 'copilot-indentation-alist '(org-mode 2))
  (add-to-list 'copilot-indentation-alist '(text-mode 2))
  (add-to-list 'copilot-indentation-alist '(clojure-mode 2))
  (add-to-list 'copilot-indentation-alist '(emacs-lisp-mode 2)))

;; ==================== gptel(源 config.el:1696-1702)====================
;; 注:Doom packages.el 里 gptel 是注释的(当年未装、配置休眠)。此处从 MELPA 激活;
;; 若不想用,注释掉即可。DeepSeek 后端读环境变量 DEEPSEEK_API_KEY。
(use-package gptel
  :defer t
  :config
  (setq gptel-model 'deepseek-reasoner
        gptel-backend (gptel-make-deepseek "DeepSeek"
                        :stream t
                        :key (getenv "DEEPSEEK_API_KEY"))))

;; ==================== chatgpt-shell 全家桶(源 config.el:328-352 + packages.el:95-103,315)====================
(use-package shell-maker :defer t)     ; chatgpt-shell / agent-shell 的公共依赖(MELPA)

(use-package chatgpt-shell
  :ensure (:host github :repo "xenodium/chatgpt-shell")
  :defer t
  :config
  (setq chatgpt-shell-deepseek-key (getenv "DEEPSEEK_API_KEY"))
  (setq chatgpt-shell-google-key   (getenv "GEMINI_API_KEY"))
  (setq chatgpt-shell-system-prompt
        "You are an expert AI assistant and senior developer.
Provide concise, accurate, and direct answers without unnecessary pleasantries.
Output code in clean blocks.")
  (require 'ob-chatgpt-shell)
  (ob-chatgpt-shell-setup))

(use-package ob-chatgpt-shell
  :ensure (:host github :repo "xenodium/ob-chatgpt-shell" :files ("*.el" "README.ORG"))
  :after chatgpt-shell)

;; ==================== agent-shell(源 config.el:1945-1955 + packages.el:320)====================
(use-package agent-shell
  :ensure (:host github :repo "xenodium/agent-shell")
  :defer t
  :config
  (setq agent-shell-anthropic-authentication
        (agent-shell-anthropic-make-authentication :login t))
  (setq agent-shell-google-authentication
        (agent-shell-google-make-authentication :login t))
  (setq agent-shell-qwen-authentication
        (agent-shell-qwen-make-authentication :login t)))

;; ==================== claude-code-ide(源 config.el:1996-2003 + packages.el:344)====================
(use-package claude-code-ide
  :ensure (:host github :repo "manzaltu/claude-code-ide.el")
  :defer t
  :commands (claude-code-ide-menu)
  :init
  (keymap-global-set "C-c C-'" #'claude-code-ide-menu))

;; ==================== svg-tag-mode(源 config.el:1705-1747 + packages.el:181,187)====================
(use-package svg-lib
  :ensure (:host github :repo "rougier/svg-lib"))

(use-package svg-tag-mode
  :hook ((prog-mode . svg-tag-mode)
         (org-mode  . svg-tag-mode))
  :config
  (require 'svg-lib)                    ; 确保 svg-lib-tag 可用
  (defconst date-re "[0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}")
  (defconst time-re "[0-9]\\{2\\}:[0-9]\\{2\\}")
  (defconst day-re "[a-zA-Z]\\{3\\}")
  (defconst user-re "[A-Za-z0-9_]+")
  (setq svg-tag-tags
        `(
          ;; 核心关键字标签
          ("TODO" . ((lambda (tag)
                       (svg-lib-tag tag nil :stroke 0 :margin 0 :background "#FFB86C" :foreground "#282A36"))))
          ("FIXME" . ((lambda (tag)
                        (svg-lib-tag tag nil :stroke 0 :margin 0 :background "#FF5555" :foreground "#F8F8F2"))))
          ("BUG" . ((lambda (tag)
                      (svg-lib-tag tag nil :stroke 0 :margin 0 :background "#FF5555" :foreground "#F8F8F2"))))
          ("DONE" . ((lambda (tag)
                       (svg-lib-tag tag nil :stroke 0 :margin 0 :background "#50FA7B" :foreground "#282A36"))))
          ("NOTE" . ((lambda (tag)
                       (svg-lib-tag tag nil :stroke 0 :margin 0 :background "#8BE9FD" :foreground "#282A36"))))
          ("DEADLINE" . ((lambda (tag)
                           (svg-lib-tag tag nil :stroke 0 :margin 0 :background "#FBAAFF" :foreground "#282A36"))))
          ;; 动态捕获:TODO(Chen): 形式
          ("\\(TODO\\)(\\([a-zA-Z0-9_]+\\)):" .
           ((lambda (tag)
              (svg-lib-tag "TODO" nil :stroke 0 :margin 0 :background "#FFB86C" :foreground "#282A36"))
            (lambda (tag)
              (svg-lib-tag tag nil :stroke 0 :margin 0 :background "#6272A4" :foreground "#F8F8F2"))))
          ;; 动态捕获:<日期> → 日历样式标签
          (,(format "\\(<%s>\\)" date-re) .
           ((lambda (tag)
              (svg-lib-tag tag nil :stroke 0 :margin 0 :padding 1 :background "#BD93F9" :foreground "#F8F8F2"))))
          )))

;; ==================== focus(源 packages.el:259;无自定义配置)====================
(use-package focus
  :ensure (:host github :repo "larstvei/Focus")
  :commands (focus-mode focus-read-only-mode))

;; ==================== nov.el:EPUB 阅读 ====================
;; 依赖外部 unzip(见文件头);esxml 依赖 elpaca 自动拉。
;; 键位:n/p 章节、t 目录、SPC/DEL 翻页、g 刷新;书签走通用 C-x r m。
(use-package nov
  :mode ("\\.epub\\'" . nov-mode)
  :config
  ;; (setq nov-text-width 80)           ; 不硬折:续行 \ 已在 display-table 隐藏,让正文自然铺到 olivetti body 宽更自然
  (defun my/nov-reading-setup ()
    "nov 阅读体验:衬线比例字体 + 行距,更像一本书。"
    ;; 字体名按 Arch 实际装的改;中文书可换 "Source Han Serif" / "Noto Serif CJK SC"
    (face-remap-add-relative 'variable-pitch :family "Noto Serif" :height 1.15)
    (setq-local line-spacing 0.2)
    (variable-pitch-mode 1)
    ;; nov 把整段渲染成一个长逻辑行,再由 Emacs 自动折行;olivetti 边距下续行标记
    ;; 会画成行尾的 \(非正文)。buffer-local display-table 把 'wrap 槽换成空格即隐藏。
    (unless (buffer-local-value 'buffer-display-table (current-buffer))
      (setq-local buffer-display-table (make-display-table)))
    (set-display-table-slot buffer-display-table 'wrap ?\s))
  ;; 不规范 EPUB:content.opf 的 unique-identifier 指向不存在的 id 时,
  ;; nov 报 "Unique identifier not found by its name: ..." 整份打不开。
  ;; 兜底:找不到具名标识符就退回第一个 identifier。:around + ignore-errors
  ;; 保证最坏情况行为如旧,不引入新问题。
  (defun my/nov-unique-identifier-fallback-a (orig content)
    "找不到具名 unique-identifier 时退回任意 identifier,避免整份 EPUB 打不开。"
    (or (ignore-errors (funcall orig content))
        (let ((id (car (esxml-node-children
                        (car (esxml-query-all "package>metadata>identifier" content))))))
          (intern (or id "nov-no-identifier")))))
  (advice-add 'nov-content-unique-identifier :around #'my/nov-unique-identifier-fallback-a)
  ;; 段落首行缩进:line-prefix/wrap-prefix 会让每条视觉行都缩进(shr 填充后每行独立),
  ;; 故改为渲染后只在【段落首行】插两个半角空格——段落首行 = 紧跟空行(或缓冲区起始)的非空行。
  (defun my/nov-indent-paragraphs ()
    "nov 渲染后给每个段落首行插入两个半角空格缩进(不含自动换行的续行)."
    (let ((inhibit-read-only t))
      (save-excursion
        (goto-char (point-min))
        (while (not (eobp))
          (when (and (not (looking-at-p "[ \t]*$"))                 ; 本行非空
                     (or (bobp)
                         (save-excursion (forward-line -1)
                                         (looking-at-p "[ \t]*$")))) ; 且上一行为空
            (insert "  "))
          (forward-line 1)))))
  (add-hook 'nov-post-html-render-hook #'my/nov-indent-paragraphs)
  :hook (nov-mode . my/nov-reading-setup))

;; 居中留白,专注阅读(配合 nov)
(use-package olivetti
  :hook (nov-mode . olivetti-mode)
  :config
  (setq olivetti-body-width 82))        ; 略大于 nov-text-width 80,容下硬折正文,避免行尾续行 \

(provide 'init-tools)
;;; init-tools.el ends here
