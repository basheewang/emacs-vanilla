;;; early-init.el --- Pre-init: GC, package.el off, frame defaults -*- lexical-binding: t; -*-

;; 启动期抬高 GC 阈值,init 结束再收敛(见 init.el 末尾)
(setq gc-cons-threshold most-positive-fixnum
      gc-cons-percentage 0.6)

;; 禁用内置 package.el —— 由 elpaca 接管
(setq package-enable-at-startup nil)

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

;;; early-init.el ends here
