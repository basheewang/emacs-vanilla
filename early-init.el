;;; early-init.el --- Pre-init: GC, package.el off, frame defaults -*- lexical-binding: t; -*-

;; 启动期抬高 GC 阈值,init 结束再收敛(见 init.el 末尾)
(setq gc-cons-threshold most-positive-fixnum
      gc-cons-percentage 0.6)

;; 禁用内置 package.el —— 由 elpaca 接管
(setq package-enable-at-startup nil)

;; *scratch* 用 fundamental-mode(默认 lisp-interaction-mode 派生自 prog-mode,启动尾声会
;; 触发 prog-mode-hook,把 copilot(启动 server)/yasnippet 等提前拉起)。改此值后,
;; copilot 与 yasnippet 延迟到真正打开代码/文本文件才加载。代价:scratch 少了 C-j 求值打印,
;; 但 C-x C-e 求值仍可用。
(setq initial-major-mode 'fundamental-mode)

;; 尽早去掉工具条/滚动条/菜单栏,避免闪烁
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(scroll-bar-mode . nil) default-frame-alist)
(menu-bar-mode -1)
(when (fboundp 'tool-bar-mode) (tool-bar-mode -1))
(when (fboundp 'scroll-bar-mode) (scroll-bar-mode -1))

;; native-comp 噪音静音
(setq native-comp-async-report-warnings-errors 'silent)

;; native-comp 缓存重定向到 var/,保持根目录整洁(其余生成物由 no-littering 收纳)
(when (fboundp 'startup-redirect-eln-cache)
  (startup-redirect-eln-cache
   (convert-standard-filename
    (expand-file-name "var/eln-cache/" user-emacs-directory))))

;; ============================================================================
;; 配置加载序列(备忘)
;; ============================================================================
;; Emacs 固定先读 early-init.el,再读 init.el。init.el 里 (require 'init-*)
;; 按书写顺序【同步、自上而下】加载 lisp/ 下各模块,最后收敛 GC、加载 custom.el。
;;
;;   early-init.el        ← 最早(GUI/包系统之前):GC 抬高、关 package.el、
;;                          scratch→fundamental、去 toolbar/scrollbar/menubar、
;;                          native-comp 缓存重定向
;;        │
;;        ▼
;;   init.el              ← 主入口:load-path 加 lisp/,依次 require:
;;        1. init-core        ← 必须第一:elpaca 引导 + use-package +
;;                              no-littering,含 elpaca-wait 阻塞等队列就绪
;;        2. init-ui
;;        3. init-completion
;;        4. init-editing
;;        5. init-nav
;;        6. init-vc
;;        7. init-lsp
;;        8. init-org
;;        9. init-latex
;;        10. init-langs
;;        11. init-chinese
;;        12. init-tools
;;      · emacs-startup-hook:GC 收敛回 64MB / 0.1
;;      · 加载 custom.el(custom-file)
;;
;; 两点非线性:
;;   (1) init-core 必须第一 —— 引导 elpaca、开 elpaca-use-package-mode、装
;;       no-littering 并 elpaca-wait 阻塞;后续模块才能安全用 use-package。
;;   (2) require 顺序 ≠ 包真正加载完的顺序 —— elpaca 是异步队列,use-package 只是
;;       登记任务,真正编译/:config 多在 after-init-hook 触发 elpaca-process-queues
;;       之后跑(除非 :demand / elpaca-wait 强制同步)。查实际次序:C-h e 看
;;       *Messages*,或 M-x elpaca-log 看队列事件。
;; ============================================================================

;;; early-init.el ends here
