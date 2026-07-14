;;; init-nav.el --- project, dired/dirvish, ibuffer, which-key, avy -*- lexical-binding: t; -*-

;; ==================== project.el(替代 doom-project-root/projectile)====================
(require 'project)

;; ==================== nerd-icons 图标基座 ====================
(use-package nerd-icons)   ; 提供 nerd-icons-insert(C-x 8 n)及 dired/ibuffer 图标

;; ==================== which-key(Emacs 30 内置)====================
(which-key-mode 1)
(with-eval-after-load 'which-key
  (setq which-key-use-C-h-commands t))     ; 源 config.el:1376-1377

;; ==================== dired + dirvish(带 nerd 图标 + 预览)====================
(with-eval-after-load 'dired
  (keymap-set dired-mode-map "r" #'wdired-change-to-wdired-mode)   ; 源 1021-1022:r 进 wdired
  (setq dired-listing-switches "-alh --group-directories-first"    ; 人类可读大小、目录置顶
        dired-dwim-target t                                        ; 双栏时默认拷到另一窗
        dired-auto-revert-buffer t                                 ; 进入即自动刷新
        dired-kill-when-opening-new-dired-buffer t))               ; 不堆积 dired buffer

(use-package dirvish
  :init (dirvish-override-dired-mode)
  :custom
  ;; nerd 图标 / 折叠单子目录 / 子树箭头 / git 状态
  ;; (权限、时间、大小交给下面的 ls 详情列,不用 file-size 属性,避免重复)
  (dirvish-attributes '(nerd-icons collapse subtree-state vc-state))
  :config
  (setq dirvish-default-layout '(0 0 0.5)                       ; 预览布局:主栏 + 右 50%
        dirvish-hide-details nil)                              ; 显示 ls 详情列:权限/时间/大小
  (defun my/dired-du-at-point ()
    "用 du -sh 显示光标处文件/目录的递归大小."
    (interactive)
    (let ((file (dired-get-filename nil t)))
      (if file
          (message "%s" (string-trim
                         (shell-command-to-string
                          (format "du -sh %s" (shell-quote-argument file)))))
        (user-error "光标处没有文件"))))
  (keymap-set dirvish-mode-map "M-s" nil)                      ; 源 1783:放行 M-s 给全局搜索
  (keymap-set dirvish-mode-map "M-]" #'dirvish-setup-menu)     ; 源 1787
  (keymap-set dirvish-mode-map "M-t" #'dirvish-layout-toggle)  ; M-t 切换右侧预览
  (keymap-set dirvish-mode-map "s" #'dirvish-quicksort)        ; s:多种排序(name/size/time/ext)
  (keymap-set dirvish-mode-map "TAB" #'dirvish-subtree-toggle) ; TAB:展开/折叠子目录树
  (keymap-set dirvish-mode-map "z" #'my/dired-du-at-point))    ; z:算光标处文件夹递归大小

;; ==================== ibuffer 分组 + nerd-icons(源 config.el:265-319)====================
(keymap-global-set "C-x C-b" #'ibuffer)

(with-eval-after-load 'ibuffer
  (setq ibuffer-formats
        '((mark modified read-only " "
           (name 30 30 :left :elide)     ; 源:30(默认 18 加宽)
           " "
           (size 9 -1 :right)
           " "
           (mode 16 16 :left :elide)
           " " filename-and-process)
          (mark " "
                (name 16 -1)
                " " filename)))
  (require 'ibuf-ext)
  (setq ibuffer-saved-filter-groups
        '(("Default"
           ;; 1. 核心配置文件(路径改为 vanilla 配置目录)
           ("Emacs Config" (filename . ".config/emacs-vanilla"))
           ;; 2. 前端/Web 框架开发
           ("Docusaurus" (or (filename . "website")
                             (mode . typescript-mode)
                             (mode . js-mode)))
           ;; 3. 语言与工具
           ("LaTeX Docs" (mode . latex-mode))
           ("C/C++" (or (mode . c-mode) (mode . c++-mode)))
           ;; 4. 系统管理与 Git
           ("Magit" (name . "^magit"))
           ("Dired" (mode . dired-mode))
           ;; 5. 兜底
           ("Org/Notes" (mode . org-mode)))))
  ;; 启动时强制加载这套分组
  (add-hook 'ibuffer-mode-hook
            (lambda ()
              (ibuffer-switch-to-saved-filter-groups "Default"))))

(use-package nerd-icons-ibuffer
  :after ibuffer
  :config
  (add-hook 'ibuffer-mode-hook #'nerd-icons-ibuffer-mode))

;; ==================== avy(源 config.el:219)====================
(use-package avy
  :init (keymap-global-set "C-c h" #'avy-goto-char))

(provide 'init-nav)
;;; init-nav.el ends here
