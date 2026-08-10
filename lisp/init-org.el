;;; init-org.el --- org 套件:核心配置 + org-modern/special-block/download/valign + 导出 -*- lexical-binding: t; -*-

;; org-directory 必须在 org 加载前设置(源 config.el:115)。
(setq org-directory "~/myproj/org/")

;; org-extra-emphasis 的 Package-Requires 声明依赖 ox-odt;但 ox-odt 是 org 内置导出后端
;; (Emacs 30.2 的 org 自带 ox-odt.el),并非独立 MELPA 包 → elpaca 找不到 recipe,报
;; "Unable to determine recipe URL" 并连累 org-extra-emphasis 失败。
;; 登记为"内置依赖"让 elpaca 跳过安装,由内置 org 满足 (require 'ox-odt)。
(with-eval-after-load 'elpaca
  (add-to-list 'elpaca-ignored-dependencies 'ox-odt))

;; org 9.7(Emacs 30.2 内置)把部分 ob-*(如 ob-asymptote)移出 core → 挪进了 org-contrib。
;; 源里 babel 加载 (asymptote . t) 需要 ob-asymptote,故先装 org-contrib 把它放进 load-path。
;; 不加 :after org,让 elpaca 直接把它的 lisp 目录挂上 load-path,org 的 babel require 才找得到。
(use-package org-contrib :ensure t)

;; ==================== org 核心(内置,源 config.el:676-863)====================
;; org 用 Emacs 30.2 内置版(:ensure nil),避免再引入内置包版本漂移(同 transient 那类坑)。
(use-package org
  :ensure nil
  :defer t                                ; 延迟到首次打开 .org 才加载,连带整条 :after org 链
  :config
  (setq org-log-done t
        org-startup-folded t
        org-use-property-inheritance t
        org-confirm-babel-evaluate nil
        org-list-allow-alphabetical t
        org-export-with-sub-superscripts nil
        org-export-headline-levels 5
        org-export-use-babel t
        org-use-speed-commands t
        org-return-follows-link t
        org-hide-emphasis-markers t
        org-special-ctrl-a/e t
        org-special-ctrl-k t
        org-src-preserve-indentation nil
        org-src-tab-acts-natively t
        org-src-content-indentation 0
        org-export-in-background nil
        org-fontify-quote-and-verse-blocks t
        org-fontify-whole-heading-line t
        org-fontify-done-headline t
        org-support-shift-select t
        org-fold-catch-invisible-edits 'smart
        org-ellipsis " ▾ "
        org-hide-leading-stars t
        ;; 内容随标题层级虚拟缩进对齐(Doom org 模块默认开,之前漏了 → image1 没对齐)
        org-startup-indented t
        org-priority-highest ?A
        org-priority-lowest ?E
        ;; 源用 all-the-icons-* face;vanilla 用 nerd-icons 体系,换成 nerd-icons-* face。
        org-priority-faces
        '((?A . nerd-icons-red)
          (?B . nerd-icons-orange)
          (?C . nerd-icons-yellow)
          (?D . nerd-icons-green)
          (?E . nerd-icons-blue)))

  ;; prettify 符号(源 711-724)。源用 setq-default(全局);这里保持一致,
  ;; 并在 org-mode-hook 显式开启 prettify-symbols-mode 让其生效。
  (setq-default prettify-symbols-alist
                '(("#+title:" . "✍")
                  ("#+author:" . "👨")
                  ("#+RESULTS:" . "🎁")
                  ("#+header:" . "󱍞")
                  ("#+OPTIONS:" . "⌥")
                  ("#+options:" . "⌥")
                  ("$+name:" . "㊔")
                  (":PROPERTIES:" . "⚙")
                  (":file" . "")
                  (":results" . "")
                  (":exports" . "󰮓")
                  ("#+begin_src" . "⏩")
                  ("#+end_src" . "⏪")))
  (add-hook 'org-mode-hook #'prettify-symbols-mode)

  ;; babel 语言(源 727-736)。防御式:只加载 ob-<lang> 文件真实存在的语言,
  ;; 缺失的(如 asymptote 已移出 org core → 需 org-contrib)自动跳过,不再整体报错。
  (org-babel-do-load-languages
   'org-babel-load-languages
   (seq-filter
    (lambda (pair)
      (or (not (cdr pair))                                   ; 关闭项直接保留
          (locate-library (format "ob-%s" (car pair)))))     ; 开启项须找得到 ob-*.el
    '((gnuplot . t)
      (latex . t)
      (asymptote . t)
      (R . t)
      (org . t)
      (js . t)
      (emacs-lisp . t)
      (calc . t))))

  ;; org-mode 局部键位:$ 插入行内公式并进入(源 739-749)
  (defun my-insert-and-move ()
    "Insert ' $$ ' and step inside."
    (interactive)
    (insert " $$ ")
    (backward-char 2))
  (defun my-org-mode-setup-bindings-h ()
    "Setup local keybindings for org-mode."
    (local-set-key (kbd "$") #'my-insert-and-move))
  (add-hook 'org-mode-hook #'my-org-mode-setup-bindings-h)

  ;; org 插件启用(源 751-758)。标题/列表样式改用 org-modern(见下,自带 :hook 启用);
  ;; org-superstar 弃用(org-modern 全包)。rainbow-mode 在 init-langs(T10)才装 → fboundp 守卫。
  (defun my-org-mode-plugins-h ()
    "Enable required minor modes for org."
    (when (fboundp 'org-special-block-extras-mode) (org-special-block-extras-mode 1))
    (when (fboundp 'rainbow-mode) (rainbow-mode 1)))
  (add-hook 'org-mode-hook #'my-org-mode-plugins-h)

  ;; 列表 TAB 缩进时循环 bullet 字符 - → + → *,配合下面 org-modern-list 的
  ;; (- ➤)(+ ✦)(* ⚘) 映射,嵌套三层就依次显示 ➤ ✦ ⚘(顶层用 - 起头)。
  ;; 有序列表标号仍按源保留 1. → 1) → A. → a) 的降级链。
  (setq org-list-demote-modify-bullet
        '(("-" . "+")
          ("+" . "*")
          ("*" . "-")
          ("1." . "1)")
          ("1)" . "A.")
          ("A." . "a)")
          ("a)" . "a.")))

  ;; 自定义 emphasis face(源 776-818)
  (defface my-org-emphasis-bold
    '((default :inherit bold)
      (((class color) (min-colors 88) (background light)) :foreground "#a60000")
      (((class color) (min-colors 88) (background dark))  :foreground "#ff8059"))
    "My bold emphasis for Org."
    :group 'org-faces)
  (defface my-org-emphasis-bold-1
    '((default :inherit bold)
      (((class color) (min-colors 88) (background light)) :foreground "#a60000")
      (((class color) (min-colors 88) (background dark))  :background "#f00059"))
    "My bold emphasis for Org-1."
    :group 'org-faces)
  (defface my-org-emphasis-italic
    '((default :inherit italic)
      (((class color) (min-colors 88) (background light)) :foreground "#005e00")
      (((class color) (min-colors 88) (background dark))  :foreground "#44bc44"))
    "My italic emphasis for Org."
    :group 'org-faces)
  (defface my-org-emphasis-underline
    '((default :inherit underline)
      (((class color) (min-colors 88) (background light)) :foreground "#813e00")
      (((class color) (min-colors 88) (background dark))  :foreground "#d0bc00"))
    "My underline emphasis for Org."
    :group 'org-faces)
  (defface my-org-emphasis-strike-through
    '((((class color) (min-colors 88) (background light)) :strike-through "#972500" :foreground "#505050")
      (((class color) (min-colors 88) (background dark))  :strike-through "#ef2b50" :foreground "#a8a8a8"))
    "My strike-through emphasis for Org."
    :group 'org-faces)
  (setq org-emphasis-alist
        '(("*" my-org-emphasis-bold-1)
          ("/" my-org-emphasis-italic)
          ("_" my-org-emphasis-underline)
          ("=" org-verbatim verbatim)
          ("~" org-code verbatim)
          ("+" my-org-emphasis-strike-through)))

  (setq org-src-block-faces
        '(("emacs-lisp" (:background "#11526F"))
          ("python" (:background "#E5FFB8"))))

  ;; org-src-lang-modes:源 append 了 ("R" . ess-r) 与 ("js" . js2);
  ;; vanilla 统一用 js-ts(见下 add-to-list),故这里去掉 js2,只保留 R→ess-r。
  (setq org-src-lang-modes
        (append org-src-lang-modes '(("R" . ess-r))))

  ;; org-tempo 结构模板(源 835-837)
  (require 'org-tempo)
  (add-to-list 'org-structure-template-alist '("d" . "details Hint"))
  (add-to-list 'org-structure-template-alist '("b" . "box"))

  ;; 保存时自动 tangle(源 840-844)
  (defun my-org-mode-save-hook-setup-h ()
    "Setup buffer local after-save-hook for babel tangling."
    (add-hook 'after-save-hook #'org-babel-tangle nil 'local))
  (add-hook 'org-mode-hook #'my-org-mode-save-hook-setup-h)

  ;; 自定义 TODO 状态(源 851-859)
  (setq org-todo-keywords
        '((sequence
           "TODO(t)" "PROJ(p)" "STRT(s)" "WAIT(w)" "HOLD(h)" "IDEA(i)"
           "|"
           "DONE(d)" "MERGED(m)" "KILL(k)" "CANCEL(c)")))
  ;; KILL / CANCEL 都属于 done 组,不给 face 会 fallback 到 org-done,和 DONE 同色。
  ;; 二者共用删除线(都表示"这条不会发生"),靠 色相 + 字重 两个通道互相区分:
  ;;   KILL   = 我主动砍掉/否决      → 暗红 + bold,有主体、留痕迹
  ;;   CANCEL = 外部原因作废、非我决定 → 灰 + normal,彻底退到背景
  ;; 暗红取 #8b2020 而非正红,避免和 agenda 里 org-warning(逾期/deadline)的警示红混淆。
  ;; 字重差异是给 TTY 的兜底:emacs -nw 不渲染 :strike-through,那时只剩色相+字重。
  (setq org-todo-keyword-faces
        '(("MERGED" . (:foreground "magenta" :weight bold))
          ("WAIT"   . (:foreground "orange"  :weight bold))
          ("KILL"   . (:foreground "#8b2020" :weight bold   :strike-through t))
          ("CANCEL" . (:foreground "gray40"  :weight normal :strike-through t))))

  ;; js 源码块用 js-ts 高亮(源 862)
  (add-to-list 'org-src-lang-modes '("js" . js-ts)))

;; ==================== org-modern:标题折叠三角 + 加粗序号 + 列表符号 ====================
;; 替代 org-superstar,还原旧 Doom 观感:▼▽ 折叠三角标题、加粗 1./2. 序号、整齐表格/标签。
;; #+keyword 交给 prettify-symbols-alist(见上)处理 → org-modern-keyword nil,避免双重替换。
(use-package org-modern
  :ensure t
  :after org
  :hook ((org-mode . org-modern-mode)
         (org-agenda-finalize . org-modern-agenda))
  :config
  (setq org-modern-star 'fold                 ; 标题用折叠三角(▶/▷ 折叠、▼/▽ 展开),反映折叠状态
        org-modern-hide-stars nil
        org-modern-keyword nil                ; 让 prettify-symbols 管 #+title/#+author 等
        ;; 无序列表符号:- → ➤,+ → ✦,* → ⚘;配合 org-list-demote-modify-bullet 三层迭代
        org-modern-list '((?- . "➤")
                          (?+ . "✦")
                          (?* . "⚘"))))

;; ==================== org-special-block-extras(源 755)====================
(use-package org-special-block-extras
  :ensure (:host github :repo "alhassy/org-special-block-extras")
  :after org)

;; ==================== org-extra-emphasis(源 821-823)====================
;; org-extra-emphasis 的 ODT 导出分支需要 kjambunathan 的 ox-odt 独立 fork(≥9.5.3.467)
;; 提供的 `org-odt-extra-styles';我们用内置 ox-odt(见顶部 elpaca-ignored-dependencies),
;; 该变量不存在 → 包内 (unless (boundp 'org-odt-extra-styles) (message ...)) 会打一条无害提示,
;; 随即自己把它设为 nil。我们只走 HTML/hugo 导出、不做 ODT,故提前 defvar 为 nil 抑掉这条提示
;; (与包自身行为完全一致,零功能损失)。
(defvar org-odt-extra-styles nil
  "Stub: 内置 ox-odt 无此变量,预先 defvar 抑制 org-extra-emphasis 的启动提示。")
(use-package org-extra-emphasis
  :ensure (:host github :repo "QiangF/org-extra-emphasis")
  :after org)

;; ==================== org-download:拖拽/剪贴板贴图(源 665-668, 846-848)====================
(use-package org-download
  :ensure (:host github :repo "abo-abo/org-download")
  :after org
  :config
  (with-eval-after-load 'dired
    (add-hook 'dired-mode-hook #'org-download-enable)))

;; ==================== 导出:ox-hugo / ox-html(源 865-872)====================
;; ox-html 的 inline-css 依赖 htmlize 做源码着色。
(use-package htmlize)

(use-package ox-hugo
  :ensure (:host github :repo "kaushalmodi/ox-hugo")
  :after ox)

(with-eval-after-load 'ox-html
  (setq org-html-htmlize-output-type 'inline-css
        org-src-fontify-natively t))

;; ==================== 标题子计数 [N] cookie(源 1873-1929)====================
(defun my/org-count-direct-children ()
  "统计当前标题下直接子标题(仅低一级)的数量."
  (save-excursion
    (org-back-to-heading t)
    (let* ((level (org-current-level))
           (end (save-excursion (org-end-of-subtree t t) (point)))
           (regexp (format "^\\*\\{%d\\} " (1+ level)))
           (count 0))
      (forward-line 1)
      (while (re-search-forward regexp end t)
        (setq count (1+ count)))
      count)))

(defun my/org-update-child-count-cookie (&optional only-existing)
  "在当前标题末尾插入/更新 [N] 子标题计数.
ONLY-EXISTING 非空时,只更新已经带 [..] 的标题."
  (save-excursion
    (org-back-to-heading t)
    (let* ((heading (org-get-heading t t t t))
           (has (string-match-p "\\[[0-9]*\\]\\s-*\\'" heading)))
      (when (or (not only-existing) has)
        (let* ((count (my/org-count-direct-children))
               (base (replace-regexp-in-string "[ \t]*\\[[0-9]*\\]\\s-*\\'" "" heading)))
          (org-edit-headline (concat base (format " [%d]" count))))))))

(defun my/org-update-all-child-count-cookies ()
  "更新当前 buffer 中所有已带 [..] cookie 的标题."
  (interactive)
  (when (derived-mode-p 'org-mode)
    (org-with-wide-buffer
     (org-map-entries (lambda () (my/org-update-child-count-cookie t))))))

;; 保存时自动刷新所有计数
(add-hook 'org-mode-hook
          (lambda ()
            (add-hook 'before-save-hook
                      #'my/org-update-all-child-count-cookies nil t)))

;; [N] cookie 高亮
(defface my/org-child-count-cookie
  '((t :foreground "white" :background "DarkOrange" :weight bold))
  "Face for [N] child-count cookies in Org headlines.")

(defun my/org-fontify-child-count ()
  "在 Org mode 中高亮显示标题末尾的 [N] 子标题计数."
  (font-lock-add-keywords
   nil
   '(("^\\*+ .*\\(\\[[0-9]+\\]\\)" 1 'my/org-child-count-cookie prepend))
   'append)
  (font-lock-flush))

(add-hook 'org-mode-hook #'my/org-fontify-child-count)

;; ==================== valign:表格竖直对齐(源 1982-1993)====================
(defun my/valign-mode-maybe ()
  "Enable `valign-mode' only in reasonably small buffers."
  (when (< (buffer-size) 50000)
    (valign-mode 1)))

(use-package valign
  :ensure (:host github :repo "casouri/valign")
  :commands valign-mode
  :hook ((org-mode markdown-mode) . my/valign-mode-maybe)
  :config
  (setq valign-fancy-bar t))

(provide 'init-org)
;;; init-org.el ends here
