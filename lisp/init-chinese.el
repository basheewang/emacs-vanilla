;;; init-chinese.el --- 中文:rime/pyim 输入法 + 简繁转换 + 农历 -*- lexical-binding: t; -*-

;; ==================== RIME 输入法(主力;源 config.el:895-911 + packages.el:290)====================
;; emacs-rime 会编译一个动态模块 librime-emacs.so,VM 前置依赖:
;;   pacman -S --needed librime gcc make   (librime 提供 .so 与头文件)
;; 首次激活输入法时若报编译错,多半是缺 librime 头文件。
(use-package rime
  ;; 源里把 default-input-method 放在 :config,但 rime 是延迟加载 → C-\ 首次可能取不到值。
  ;; 提到 :init(启动即设),按 C-\ 就能直接唤起 rime(顺带触发加载)。
  :init
  (setq-default default-input-method "rime")
  :config
  ;; 源 901:caron(ˇ)作为 inline 英文临时触发键
  (setq rime-inline-ascii-trigger 'caron)
  ;; 源 904:RIME 用户数据目录。仍指向 Doom 下已配好的 rime 目录(复用你现成的方案/词库);
  ;; 若想让 vanilla 完全独立,改成 "~/.config/emacs-vanilla/rime/" 并把 schema/userdb 拷过去。
  (setq rime-user-data-dir "~/.config/emacs/.local/cache/rime/")
  ;; 源 907:显式给出 librime 路径,规避某些环境下的探测冲突
  (setq rime-librime-paths '("/usr/lib/librime.so" "/usr/local/lib/librime.so")))

;; ==================== pyim(备用输入法;源 config.el:881-889 + packages.el:105-110)====================
;; rime 为默认 IM;pyim 作为备选,仅在被调用时才加载,故词库随 pyim 加载后启用(与源一致)。
(use-package pyim
  :defer t
  :config
  (setq pyim-page-tooltip 'popup)   ; 候选词用 popup 浮窗
  (setq pyim-cloudim 'baidu)        ; 云输入用百度
  (pyim-isearch-mode 1))            ; isearch 里也能拼音搜中文

;; 基础拼音词库(源 886-887)
(use-package pyim-basedict
  :after pyim
  :config (pyim-basedict-enable))

;; 清华扩展词库(源 888-889 + packages.el:106-110)
(use-package pyim-tsinghua-dict
  :ensure (:host github :repo "redguardtoo/pyim-tsinghua-dict")
  :after pyim
  :config (pyim-tsinghua-dict-enable))

;; ==================== 简繁转换(源 packages.el:151-156)====================
;; gucong/emacs-chinese-conv:提供 chinese-conv / chinese-conv-replace 交互命令。
;; 默认后端走系统 opencc,VM 需:pacman -S --needed opencc。
;; 源里只声明了包、无配置、无键位;此处照此仅登记命令,不擅自绑键。
(use-package chinese-conv
  :ensure (:host github :repo "gucong/emacs-chinese-conv")
  :commands (chinese-conv chinese-conv-replace))

;; ==================== 农历 / 日历(源 config.el:1053-1089 + packages.el:138-142)====================
(use-package cal-china-x
  :ensure (:host github :repo "xwl/cal-china-x")
  :after calendar
  :config
  (cal-china-x-setup)
  ;; 源 1058-1059:周一作周首、标出节假日
  (setq calendar-week-start-day 1
        calendar-mark-holidays-flag t)
  ;; 源 1063-1069:侧栏显示 ISO 周数(醒目色)
  (setq calendar-intermonth-text
        '(propertize
          (format "%2d"
                  (car
                   (calendar-iso-from-absolute
                    (calendar-absolute-from-gregorian (list month day year)))))
          'font-lock-face 'font-lock-warning-face))
  ;; 源 1070-1072:周数栏表头 "Wk"
  (setq calendar-intermonth-header
        (propertize "Wk" 'font-lock-face 'font-lock-keyword-face)))

;; -------- 周末着色(源 config.el:1078-1089)--------
;; 用 advice 在生成每月日历后,把周六/周日标成不同颜色。
(defun my-calendar-highlight-weekends (month year _indent)
  "After generating the calendar MONTH and YEAR, highlight weekend days."
  (let ((last-day (calendar-last-day-of-month month year)))
    (dotimes (i last-day)
      (let ((date (list month (1+ i) year)))
        (if (or (= (calendar-day-of-week date) 0)    ; 0 = 周日
                (= (calendar-day-of-week date) 6))   ; 6 = 周六
            (calendar-mark-visible-date date 'font-lock-doc-string-face))))))
(advice-add 'calendar-generate-month :after #'my-calendar-highlight-weekends)

(provide 'init-chinese)
;;; init-chinese.el ends here
