;;; init-ui.el --- theme, fonts, CJK, modeline, decorations -*- lexical-binding: t; -*-

;; ---------- 主题 ----------
;; whiteboard 为内置主题(custom-safe-themes 见 custom.el,T13)
(load-theme 'whiteboard t)

;; ---------- 行号 ----------
;; 只在文件类缓冲区显示,避免 dashboard/vterm/特殊缓冲区被污染(比 global 模式干净)
(setq display-line-numbers-type t)
(dolist (hook '(prog-mode-hook text-mode-hook conf-mode-hook))
  (add-hook hook #'display-line-numbers-mode))

;; ---------- 字体(config.el:38-46,size 20 → :height 200)----------
(set-face-attribute 'default nil
                    :font "IosevkaTerm Nerd Font Mono" :height 200 :weight 'regular)
(set-face-attribute 'variable-pitch nil
                    :font "IosevkaTerm Nerd Font Mono" :height 200)

;; ---------- CJK fontset(config.el:52-66 原文迁移)----------
(defun my-cjk-font ()
  "先设置基础 CJK 字符集(覆盖绝大多数常用汉字)."
  (dolist (charset '(kana han cjk-misc symbol bopomofo hangul))
    (cond ((eq charset 'hangul)
           (set-fontset-font t charset (font-spec :family "Noto Serif KR" :size 20)))
          (t
           (set-fontset-font t charset (font-spec :family "FZSongKeBenXiuKai-R-GBK" :size 20)))))
  ;; 扩展区汉字(Ext-B/C/D/E/F/G):放在最前面优先匹配
  (set-fontset-font t
                    '(#x20000 . #x3FFFF)
                    (font-spec :family "SimSun-ExtB" :size 20)
                    nil
                    'prepend))
(add-hook 'after-setting-font-hook #'my-cjk-font)
(add-hook 'server-after-make-frame-hook #'my-cjk-font) ; daemon/emacsclient 兜底

;; ---------- modeline:内置轻量 + minions 收纳 minor-mode ----------
(use-package minions
  :config (minions-mode 1))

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
  (dashboard-setup-startup-hook))

;; ---------- pulse 替代 nav-flash:大跳转时高亮当前行 ----------
(defun my-pulse-line (&rest _)
  (pulse-momentary-highlight-one-line (point)))
(dolist (cmd '(scroll-up-command scroll-down-command
               recenter-top-bottom other-window))
  (advice-add cmd :after #'my-pulse-line))

(provide 'init-ui)
;;; init-ui.el ends here
