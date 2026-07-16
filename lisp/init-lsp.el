;;; init-lsp.el --- eglot, flymake, flyover, apheleia, treesit(-fold), breadcrumb -*- lexical-binding: t; -*-

;; ==================== eglot(内置)+ company 融合(源 config.el:401-417)====================
(use-package eglot
  :ensure nil                             ; Emacs 30 内置(连同匹配的 jsonrpc/eldoc)
  :config
  (add-hook 'eglot-managed-mode-hook
            (lambda ()
              ;; 混合后端:LSP capf + yasnippet + 当前文件单词
              (setq-local company-backends
                          '((company-capf :with company-yasnippet company-dabbrev-code)))
              (setq-local company-idle-delay 0.1)
              ;; 保存前用 LSP 格式化(buffer-local)——仅当该 server 支持格式化时才挂。
              ;; 否则无格式化能力的 server(如 markdown 的 marksman)会在存盘时报
              ;; "Server can't format!" 并阻断保存。
              (when (eglot-server-capable :documentFormattingProvider)
                (add-hook 'before-save-hook #'eglot-format-buffer nil t)))))

;; ==================== flymake(内置)导航键(源 config.el:1842-1848)====================
;; M-g m(consult-flymake 诊断列表)已在 init-completion 绑定;这里加 flymake 内的上/下跳转。
(with-eval-after-load 'flymake
  (keymap-set flymake-mode-map "M-g n" #'flymake-goto-next-error)
  (keymap-set flymake-mode-map "M-g p" #'flymake-goto-prev-error))

;; Elisp 无 LSP,但 flymake 有内置 elisp 后端(byte-compile + checkdoc),手动开启;
;; 于是 flyover 也能在 elisp 缓冲区显示诊断。(其它非 LSP 语言想要 flymake 自行加 hook)
(add-hook 'emacs-lisp-mode-hook #'flymake-mode)

;; checkdoc(elisp flymake 后端之一)只认 ASCII 句末标点(. ! ? 等),对中文 docstring 的
;; 全角句号"。"会误报 "First sentence should end with punctuation"。这里 advise 稳定公共函数
;; checkdoc-create-error:当这条错误、且报错处收尾是全角 。!? 时视为通过——教它认全角,
;; 而非整条关掉 checkdoc(byte-compile 那半仍在,真 bug 照样报)。
(with-eval-after-load 'checkdoc
  (defun my/checkdoc-accept-cjk-sentence-end-a (orig text start end &optional unfixable)
    "让 checkdoc 接受全角句末标点(。?!)作为首句结尾,消除对中文 docstring 的误报。"
    (if (and (equal text "First sentence should end with punctuation")
             (save-excursion
               (goto-char start)
               ;; 报错位置在标点【处】或【后】两种约定都覆盖
               (or (memq (char-after)  '(?。 ?？ ?！))
                   (memq (char-before) '(?。 ?？ ?！)))))
        nil                                            ; 全角标点收尾 → 不报错
      (funcall orig text start end unfixable)))
  (advice-add 'checkdoc-create-error :around #'my/checkdoc-accept-cjk-sentence-end-a))

;; ==================== flyover:悬浮显示诊断(源 config.el:1790-1839)====================
(use-package flyover
  :ensure (:host github :repo "konrad1977/flyover")
  :hook (flymake-mode . flyover-mode)
  :config
  (setq flyover-checkers '(flymake)        ; flymake-only(弃 flycheck)
        flyover-levels '(error warning info))
  ;; 外观与主题融合
  (setq flyover-use-theme-colors t
        flyover-background-lightness 50
        flyover-text-tint 'lighter
        flyover-text-tint-percent 80
        flyover-icon-tint 'lighter
        flyover-icon-tint-percent 50
        flyover-icon-background-tint 'darker
        flyover-icon-background-tint-percent 50)
  ;; 边框/图标(pill 胶囊样式)
  (setq flyover-info-icon "🛈"
        flyover-warning-icon "⚠"
        flyover-error-icon "✘"
        flyover-border-style 'pill
        flyover-border-match-icon t
        flyover-icon-left-padding 0.9
        flyover-icon-right-padding 0.9)
  ;; 虚拟行/布局
  (setq flyover-hide-checker-name t
        flyover-show-virtual-line t
        flyover-virtual-line-type 'curved-dotted-arrow
        flyover-line-position-offset 1
        flyover-wrap-messages t
        flyover-max-line-length 80)
  (setq flyover-show-error-id t)
  ;; 防抖/性能
  (setq flyover-debounce-interval 0.25
        flyover-cursor-debounce-interval 0.35
        flyover-display-mode 'always
        flyover-hide-during-completion t))  ; 补全弹窗时隐藏,避免视觉冲突

;; ==================== apheleia:外部格式化工具 on-save ====================
;; 与上面的 eglot-format-buffer 互补:LSP 有格式化能力的走 eglot,其余走外部工具(black/prettier/...)。
(use-package apheleia
  :init (apheleia-global-mode 1))

;; ==================== treesit(内置,源 config.el:1656-1677)====================
(with-eval-after-load 'treesit
  ;; 新装 grammar 放 vanilla 目录;同时复用旧 Doom 已编译的 .so(零摩擦,过渡期用)
  (add-to-list 'treesit-extra-load-path
               (expand-file-name "tree-sitter" user-emacs-directory))
  (add-to-list 'treesit-extra-load-path
               (expand-file-name "~/.config/emacs/.local/cache/tree-sitter"))
  (defun my/enable-rainbow-delimiters-for-ts ()
    "从 treesit 高亮特性中剔除 bracket/delimiter,复活 rainbow-delimiters."
    (when (boundp 'treesit-font-lock-feature-list)
      (setq-local treesit-font-lock-feature-list
                  (mapcar (lambda (level)
                            (remq 'bracket (remq 'delimiter level)))
                          treesit-font-lock-feature-list))
      (treesit-font-lock-recompute-features)))
  (add-hook 'js-ts-mode-hook #'my/enable-rainbow-delimiters-for-ts)
  (add-hook 'typescript-ts-mode-hook #'my/enable-rainbow-delimiters-for-ts)
  (add-hook 'tsx-ts-mode-hook #'my/enable-rainbow-delimiters-for-ts))

;; ==================== treesit-fold(源 config.el:2006-2020)====================
;; 源用 M-o f 前缀,与 hideshow(M-o,minor-map 优先级更高)冲突 → 改 C-c f 前缀。
(use-package treesit-fold
  :ensure (:host github :repo "emacs-tree-sitter/treesit-fold")
  :hook ((prog-mode . treesit-fold-mode)
         (prog-mode . treesit-fold-indicators-mode))
  :config
  (setq treesit-fold-line-count-show t              ; 折叠处显示省略行数
        treesit-fold-indicators-fringe 'left-fringe)
  (keymap-set prog-mode-map "C-c f t" #'treesit-fold-toggle)
  (keymap-set prog-mode-map "C-c f o" #'treesit-fold-open)
  (keymap-set prog-mode-map "C-c f c" #'treesit-fold-close)
  (keymap-set prog-mode-map "C-c f O" #'treesit-fold-open-all)
  (keymap-set prog-mode-map "C-c f C" #'treesit-fold-close-all))

;; ==================== breadcrumb:顶栏面包屑(源 config.el:1977-1980)====================
(use-package breadcrumb
  :ensure (:host github :repo "joaotavora/breadcrumb")
  :hook (prog-mode . breadcrumb-local-mode))

(provide 'init-lsp)
;;; init-lsp.el ends here
