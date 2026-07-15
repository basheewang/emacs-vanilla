;;; init-completion.el --- vertico stack + company stack -*- lexical-binding: t; -*-

;; ==================== minibuffer 补全 ====================
(use-package vertico
  :init (vertico-mode 1)
  :custom (vertico-cycle t))   ; 到头循环:第一项按 ↑ 跳到最后一项,末项按 ↓ 回到第一项

(use-package orderless
  :custom
  (completion-styles '(orderless basic))
  ;; 文件补全风格链:basic(前缀,保证 TAB 补全 + 目录导航流畅)→ partial-completion
  ;; (/u/s/l → /usr/share/lib)→ orderless(前两者无命中时才回退,做子串/乱序模糊)。
  ;; 风格按序尝试、首个有结果者胜出:有前缀匹配走 basic 依旧快;打中间片段(如 "fig"
  ;; 命中 config.el)前缀无果 → 落到 orderless 模糊。既保住 / 与 ~ 路径导航,又能模糊选文件。
  (completion-category-overrides '((file (styles basic partial-completion orderless)))))

(use-package marginalia
  :init (marginalia-mode 1))

(use-package nerd-icons-completion
  :after marginalia
  :config
  (nerd-icons-completion-mode 1)
  (add-hook 'marginalia-mode-hook #'nerd-icons-completion-marginalia-setup))

;; vertico 走 childframe(居中浮窗;-nw 终端下自动退回普通底部 minibuffer)
(use-package vertico-posframe
  :after vertico
  :init (vertico-posframe-mode 1)
  :custom
  (vertico-posframe-poshandler #'posframe-poshandler-frame-center)
  (vertico-posframe-border-width 2)
  (vertico-posframe-parameters '((left-fringe . 8) (right-fringe . 8))))

(use-package consult)
(use-package embark)
(use-package embark-consult :after (embark consult))

;; -------- consult 自定义 defun(源 config.el:192-196, 1605-1630)--------
(defun my/consult-line-all-buffers ()
  "Search lines across ALL buffers (not just the current project)."
  (interactive)
  (let ((current-prefix-arg '(4)))          ; 等价于按了 C-u
    (call-interactively #'consult-line-multi)))

(defun consult-line-with-region ()
  "Get matched line for the selected string in current buffer."
  (interactive)
  (if (use-region-p)
      (let ((text (buffer-substring-no-properties
                   (region-beginning)
                   (region-end))))
        (deactivate-mark)
        (consult-line text))
    (consult-line)))

(defun my-consult-ripgrep-at-point ()
  "在当前 Project 根目录下,搜索光标下的单词."
  (interactive)
  (let ((default-directory (or (when-let ((pr (project-current)))
                                 (project-root pr))
                               default-directory))
        (word (thing-at-point 'symbol t)))    ; 获取光标下的单词
    (consult-ripgrep nil (if word (regexp-quote word) nil))))

(with-eval-after-load 'consult
  ;; 源 config.el:1617-1623:去掉 -p,保留 -i(忽略大小写)
  (setq consult-fd-args
        (if (executable-find "fdfind")
            "fdfind --color=never -i -u"
          "fd --color=never -i -u")))

;; -------- consult 键位(源 config.el:186-209, 1615, 1635;全部 keymap-global-set)--------
(keymap-global-set "M-s r" #'consult-ripgrep)
(keymap-global-set "M-s f" #'consult-fd)
(keymap-global-set "M-s l" #'consult-line)          ; 极速单文件内搜索
(keymap-global-set "M-s L" #'consult-locate)
(keymap-global-set "M-s B" #'my/consult-line-all-buffers)  ; 全部 buffer
(keymap-global-set "M-s b" #'consult-line-multi)           ; 当前 project 的 buffer
(keymap-global-set "M-s d" #'my-consult-ripgrep-at-point)  ; 光标下单词
(keymap-global-set "M-g i" #'consult-imenu)               ; 函数/标题大纲跳转
(keymap-global-set "M-g m" #'consult-flymake)             ; 诊断(eglot 走 flymake)
(keymap-global-set "M-y"   #'consult-yank-pop)            ; 剪贴板历史可视化
(keymap-global-set "C-x m" #'consult-buffer)             ; 整合最近文件与 buffer
(keymap-global-set "C-c *" #'consult-line-with-region)
(keymap-global-set "C-;"   #'embark-act)                 ; Doom 默认 embark 键
;; 注:M-g x(旧 consult-lsp-diagnostics)已剔除;M-g f(consult-flycheck)移至 T7 与 flycheck 一起。

;; ==================== 代码补全:company ====================
(use-package company
  :init
  (setq company-global-modes '(not dired-mode))   ; 文件管理器里不要 company(否则抢 TAB 等键)
  (global-company-mode 1)
  :config
  ;; 源 config.el:358-369
  (company-tng-mode)                          ; TNG:Tab-and-Go,TAB 选中并虚拟上屏
  (setq company-idle-delay 0.1
        company-minimum-prefix-length 2
        company-selection-wrap-around t
        company-require-match 'never
        company-show-quick-access t           ; 候选项旁显示 1-0 数字快捷键
        company-tooltip-limit 12)
  ;; company-ispell 用的英文词典(源 config.el:131 的 english-words.txt,路径改 vanilla 目录)。
  ;; 需把 english-words.txt 拷到 ~/.config/emacs-vanilla/(资源文件,T13 统一处理)。
  (setq company-ispell-dictionary
        (expand-file-name "english-words.txt" user-emacs-directory))
  ;; 源 config.el:377:C-j 显式强制上屏当前选中
  (keymap-set company-active-map "C-j" #'company-complete-selection))

;; 散文缓冲区(text/org/markdown 均派生自 text-mode)追加 company-ispell 后端,
;; 让 english-words.txt 词典进入候选。分号 :separate 让各后端分组不互相淹没。
(defun my/company-prose-backends ()
  "Enable english-words dictionary completion in prose buffers."
  (setq-local company-backends
              '((company-capf company-dabbrev company-ispell :separate))))
(add-hook 'text-mode-hook #'my/company-prose-backends)

(use-package company-box
  :hook (company-mode . company-box-mode)
  :config
  (setq company-box-doc-delay 0.5))           ; 源 386:停留 0.5 秒弹文档侧栏

;; 选中项配色(源 config.el:389-396,custom-set-faces! → custom-set-faces)
(custom-set-faces
 '(company-tooltip-selection ((t (:background "#FFCCCC" :foreground "#000000" :weight bold))))
 '(company-tooltip-common-selection ((t (:foreground "#D32F2F" :weight bold)))))

;; ==================== cape(源 config.el:1429-1451)====================
(use-package cape
  :defer t
  :init
  ;; cape-file:字符串里输入 / 或 ~/ 时自动补全文件路径(刚需)
  ;; 注:cape-dabbrev 源里故意注释(与 company-dabbrev 重复),此处不加
  (add-to-list 'completion-at-point-functions #'cape-file)
  ;; 只在 Emacs Lisp 里启用符号 / block 补全(buffer-local)
  (add-hook 'emacs-lisp-mode-hook
            (lambda ()
              (add-hook 'completion-at-point-functions #'cape-elisp-symbol nil t)
              (add-hook 'completion-at-point-functions #'cape-elisp-block nil t)))
  ;; 只在 LaTeX 里挂 tex 补全(buffer-local)
  (add-hook 'latex-mode-hook
            (lambda ()
              (add-hook 'completion-at-point-functions #'cape-tex nil t))))

(provide 'init-completion)
;;; init-completion.el ends here
