;;; init-ui.el --- theme, fonts, CJK, modeline, decorations -*- lexical-binding: t; -*-

;; ---------- 主题 ----------
;; whiteboard 为内置主题(custom-safe-themes 见 custom.el,T13)
(load-theme 'whiteboard t)

;; ---------- 行号 ----------
;; 只在文件类缓冲区显示,避免 dashboard/vterm/特殊缓冲区被污染(比 global 模式干净)
(setq display-line-numbers-type t)
(setq-default display-line-numbers-width 3        ; 最小 3 位即可
              display-line-numbers-widen t
              display-line-numbers-grow-only t)   ; 位数增长后不回缩,滚动时正文不左右跳

;; 把行号面板钉死成等宽,免疫任何 variable-pitch / mixed-pitch 重映射
(set-face-attribute 'line-number nil
                    :inherit 'default :family "IosevkaTerm Nerd Font Mono")
(set-face-attribute 'line-number-current-line nil
                    :inherit 'default :family "IosevkaTerm Nerd Font Mono")

(dolist (hook '(prog-mode-hook text-mode-hook conf-mode-hook))
  (add-hook hook #'display-line-numbers-mode))

;; ---------- 光标 ----------
;; ---------- 终端(-nw)光标:cursor-type 在 tty 无效,用 DECSCUSR 让终端画方块 ----------
(defun my/tty-cursor-box ()
  "2 means steady block cursor, 6 means steady bar cursor."
  (send-string-to-terminal "\e[2 q"))   ; 2 = 稳定方块
(defun my/tty-cursor-bar ()
  "6 means steady bar cursor, 2 means steady block cursor."
  (send-string-to-terminal "\e[6 q"))   ; 6 = 稳定竖线(退出时还原)
(unless (display-graphic-p)
  (add-hook 'tty-setup-hook       #'my/tty-cursor-box)   ; 每个 tty frame 建立时设置
  (add-hook 'kill-emacs-hook      #'my/tty-cursor-bar)   ; 退出 Emacs 时还原,免得终端一直是方块
  (my/tty-cursor-box))                                    ; 当前 frame 立即生效

(blink-cursor-mode -1)               ; Doom 默认不闪烁;想闪就删掉这行

;; ---------- 当前行高亮(Doom 默认开的 global-hl-line-mode)----------
(global-hl-line-mode 1)

;; ---------- 选区 region 配色(源 config.el:222-224)----------
;; 放在 load-theme 之后,盖掉主题自带的 region 配色;用 set-face-attribute 与上面字体写法一致。
(set-face-attribute 'region nil :background "#E66" :foreground "#ffffff")

;; ---------- 字体 ----------
;; 单位提醒:set-face-attribute 的 :height 整数 = 1/10 磅(point),故 200 = 20pt。
;; (对比:font-spec 的 :size 整数 = 像素,浮点 = 磅——两者别混,见下方 CJK。)
(set-face-attribute 'default nil
                    :font "IosevkaTerm Nerd Font Mono" :height 200 :weight 'regular)
(set-face-attribute 'variable-pitch nil
                    :font "IosevkaTerm Nerd Font Mono" :height 200)

;; 关键:允许 Emacs 对 symbol/emoji 类字符做 fontconfig 逐字兜底。
;; 默认值 t 会把 symbol script 锁死在默认字体上、缺字也不回退,导致像 🛈(U+1F6C8,
;; script=symbol)在中文/默认字体都没有时直接 "no font available"。设 nil 后 Emacs 才会
;; 按 fontconfig 找到 Symbola 等覆盖字体——这正是同样 my-cjk-font 在 Doom 能自动回退
;; Symbola、vanilla 不能的根因(Doom 核心把此变量设为 nil)。
(setq use-default-font-for-symbols nil)

;; CJK 光学校正:同一字号下,多数汉字字形比等磅的等宽拉丁字母"矮一圈"(设计使然)。
;; 下方 my-cjk-font 已让中文【跟随 default 字号】(不再硬钉像素),这里再按家族给一个放大
;; 系数,把中文抬到与英文视觉齐平。数字自己在 VM 上眼校:偏小→调大(1.2/1.25),偏大→调小。
(setq face-font-rescale-alist
      '(("FZSongKeBenXiuKai-R-GBK" . 1.05)
        ("Noto Serif KR"           . 1.05)
        ("SimSun-ExtB"             . 1.05)))

;; ---------- CJK fontset(config.el:52-66 原文迁移)----------
(defun my-cjk-font (&optional frame)
  "为 FRAME(缺省当前帧)设置 CJK 字符集字体。仅图形帧生效。"
  (when (display-graphic-p frame)
    (with-selected-frame (or frame (selected-frame))
      ;; 汉字/假名/注音等:主用宋刻本秀楷。
      ;; 【不写 :size】——让 CJK 跟随 default 字号(20pt);字号统一,再靠上面的
      ;; face-font-rescale-alist 做光学放大。旧版写 :size 20(整数=20像素)与 default
      ;; 的 20pt(≈26.7px+)单位不一致,正是"中文小一圈"的根因。
      (dolist (charset '(kana han cjk-misc bopomofo))
        (set-fontset-font t charset (font-spec :family "FZSongKeBenXiuKai-R-GBK")))
      (set-fontset-font t 'hangul (font-spec :family "Noto Serif KR"))
      ;; 扩展区汉字(Ext-B/C/D/E/F/G):放在最前面优先匹配
      (set-fontset-font t
                        '(#x20000 . #x3FFFF)
                        (font-spec :family "SimSun-ExtB")
                        nil
                        'prepend)
      ;; ---- symbol / emoji 兜底(修复 🛈 U+1F6C8 等符号显示为豆腐块)----
      ;; describe-char 已确认 🛈 的 script: symbol。symbol 主字体是中文字体、不含 🛈,
      ;; 必须再 append 含该字形的字体兜底(Doom 靠 doom-init-fonts-h 的
      ;;   (set-fontset-font t 'symbol emoji-font nil 'append) 实现,emoji-font 在你 VM 上
      ;;   命中 "Noto Color Emoji")。
      ;; 这里【不做可用性判断】(上一版 member 判断没命中导致 append 没执行 → no font),
      ;; 直接把候选逐个 append:没装的 Emacs 渲染时自动跳过,无害;再按 emoji 平面【码位范围】
      ;; 补一层(某些构建按范围比按 script 更稳)。
      (set-fontset-font t 'symbol (font-spec :family "FZSongKeBenXiuKai-R-GBK"))
      (dolist (fam '("Noto Color Emoji" "Noto Emoji" "Symbola" "Symbols Nerd Font Mono"))
        (set-fontset-font t 'symbol (font-spec :family fam) nil 'append)
        (set-fontset-font t 'emoji  (font-spec :family fam) nil 'append)
        (set-fontset-font t '(#x1F000 . #x1FAFF) (font-spec :family fam) nil 'append)))))

;; 触发时机(关键,别改回 after-setting-font-hook):
;; 上面第 21 行用 set-face-attribute 设 default 字体,【不会】触发 after-setting-font-hook
;; (那个 hook 只由 set-frame-font 触发——Doom 设字体正好走 set-frame-font,所以老配置里
;;  挂 after-setting-font-hook 能生效;vanilla 普通 GUI 启动不走 set-frame-font,hook 空挂,
;;  fontset 从没被改 → 汉字回退到 fontconfig 默认中文字体)。
;; 故改为:立即主动调用一次(非 daemon 的初始 GUI 帧)+ 挂 after-make-frame-functions
;; (daemon/emacsclient 及后续新建帧兜底;非图形帧自动跳过)。
(add-hook 'after-make-frame-functions #'my-cjk-font)
(my-cjk-font)

;; ---------- modeline:内置轻量 + minions 收纳 minor-mode ----------
(use-package minions
  :config (minions-mode 1))

(column-number-mode 1)                  ; modeline 显示 行:列(内置 mode-line-position)
;; 行号 ?? 熔断:point 附近平均行宽 > 该值时 Emacs 放弃扫行号显示 ??(默认 200)。
;; CSV/日志单行动辄数百列会命中它 → 调大。列号只看当前行,不受此限,故不受影响。
(setq line-number-display-limit-width 400000)

;; ---------- nyan(config.el:1957-1963)----------
(use-package nyan-mode
  :config
  (setq nyan-bar-length 16        ; 彩虹条长度
        nyan-animate-nyancat t    ; 让猫动起来
        nyan-wavy-trail t)        ; 彩虹呈波浪状
  (nyan-mode 1))

;; ---------- minimap ----------
(use-package minimap
  :custom (minimap-window-location 'right))

;; ---------- hl-todo(替代 Doom hl-todo 模块)----------
(use-package hl-todo
  :hook (prog-mode . hl-todo-mode))

;; ---------- ligature(替代 Doom ligatures 模块;先给最小集,可按需扩充)----------
(use-package ligature
  :config
  (ligature-set-ligatures 't '("www"))
  (global-ligature-mode t))

;; ---------- dashboard(轻量启动屏,替代 doom-dashboard)----------
(use-package dashboard
  :config
  (setq dashboard-items '((recents . 5) (projects . 5))
        dashboard-startup-banner 'logo)
  ;; dashboard 1.9.0:dashboard-set-footer 已废弃,启动屏由 dashboard-startupify-list
  ;; 这个渲染函数列表控制。取默认列表、删掉 dashboard-insert-footer 即去掉底部语录。
  (setq dashboard-startupify-list '(dashboard-insert-banner
                                    dashboard-insert-newline
                                    dashboard-insert-banner-title
                                    dashboard-insert-newline
                                    dashboard-insert-navigator
                                    dashboard-insert-newline
                                    dashboard-insert-init-info
                                    dashboard-insert-items
                                    dashboard-insert-newline))
  (dashboard-setup-startup-hook)
  ;; elpaca 异步加载:dashboard 在 emacs-startup-hook 跑完之后才加载,`dashboard-setup-
  ;; startup-hook' 挂的"设为开屏 buffer"钩子已错过 → *scratch* 成主窗、dashboard 事后被
  ;; display-buffer 塞进侧窗(于是 C-x 1 报 "Cannot make side window the only window")。
  ;; 显式把开屏 buffer 钉成 *dashboard*,绕开 hook 时序问题。
  (setq initial-buffer-choice
        (lambda () (get-buffer-create dashboard-buffer-name)))

  ;; ================= dashboard 数字快捷 + 彩色 [N] 标号 =================
  ;; 合并列表:最近文件(前5)在前、项目(前5)在后,连续编号
  (defun my/dashboard-item-targets ()
    "返回 (TYPE . PATH) 合并列表:最近文件前5 + 项目前5."
    (append
     (mapcar (lambda (f) (cons 'file f))
             (seq-take (bound-and-true-p recentf-list) 5))
     (mapcar (lambda (p) (cons 'project p))
             (when (fboundp 'project-known-project-roots)
               (seq-take (project-known-project-roots) 5)))))
  ;; 数字键直达:1-5 最近文件,6-9/0 项目(0 = 第 10 项)
  (defun my/dashboard-open-item (n)
    "打开合并列表第 N 项(1-based;0 表示第 10 项)."
    (let* ((idx (if (= n 0) 9 (1- n)))
           (target (nth idx (my/dashboard-item-targets))))
      (pcase target
        (`(file . ,f)    (find-file f))
        (`(project . ,p) (dired p))
        (_ (message "No dashboard item #%d" n)))))
  (dolist (k '("1" "2" "3" "4" "5" "6" "7" "8" "9" "0"))
    (let ((key k))
      (keymap-set dashboard-mode-map key
                  (lambda () (interactive)
                    (my/dashboard-open-item (string-to-number key))))))

  ;; 可见的 [N] 标号:连续编号(第 10 显示为 0);数字上色,括号不上色
  (defface my-dashboard-number-face
    '((t :foreground "#2E86DE" :weight bold))
    "Dashboard 条目编号的配色.")
  (defvar my/dashboard-item-counter 0)
  (defun my/dashboard--reset-counter (&rest _) (setq my/dashboard-item-counter 0))
  (defun my/dashboard--number-item (args)
    "为 dashboard 条目 widget 的 :tag 前缀彩色 [N](ARGS 为 `widget-create' 参数)."
    (when (eq (plist-get (cdr args) :button-face) 'dashboard-items-face)
      (let ((tag (plist-get (cdr args) :tag)))
        (when (stringp tag)
          (setq my/dashboard-item-counter (1+ my/dashboard-item-counter))
          (let* ((label (number-to-string (mod my/dashboard-item-counter 10))) ; 10 → 0
                 (prefix (concat "["
                                 (propertize label 'face 'my-dashboard-number-face)
                                 "] ")))
            (setcdr args (plist-put (cdr args) :tag (concat prefix tag)))))))
    args)
  ;; 每次整体渲染前计数归零(连续编号跨分区、刷新不累加)
  (when (fboundp 'dashboard-insert-startupify-lists)
    (advice-add 'dashboard-insert-startupify-lists :before #'my/dashboard--reset-counter))
  (advice-add 'widget-create :filter-args #'my/dashboard--number-item))

;; ---------- pulse 替代 nav-flash:大跳转时高亮当前行 ----------
(defun my-pulse-line (&rest _)
  "Pulse the current line after certain commands."
  (pulse-momentary-highlight-one-line (point)))
(dolist (cmd '(scroll-up-command
               scroll-down-command
               recenter-top-bottom other-window))
  (advice-add cmd :after #'my-pulse-line))

(provide 'init-ui)
;;; init-ui.el ends here
