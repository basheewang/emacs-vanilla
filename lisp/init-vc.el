;;; init-vc.el --- magit + diff-hl -*- lexical-binding: t; -*-

;; Magit 需要较新的 transient,而 transient 是 Emacs 内置包(30.2 自带 0.7.x,过旧)。
;; elpaca 默认不覆盖内置包,必须显式声明,让 elpaca 装新版并排在 magit 之前构建,
;; 否则 magit 报 "Outdated dependency. transient 0.7.x installed, 0.13 required"。
(use-package transient :ensure t)
(elpaca-wait)   ; 确保 transient 新版先装好,magit 再构建

;; ==================== magit(源 config.el:1210-1216)====================
(use-package magit
  :bind ("C-x g" . magit-status)
  :config
  (setq magit-diff-hide-trailing-cr-characters t)
  (setopt magit-format-file-function #'magit-format-file-nerd-icons)  ; Magit 4:文件名带 nerd 图标
  (custom-set-faces
   '(git-commit-summary ((t (:weight bold))))))

;; ==================== diff-hl(替代 Doom vc-gutter +pretty)====================
(use-package diff-hl
  :init (global-diff-hl-mode 1)
  :hook ((magit-pre-refresh  . diff-hl-magit-pre-refresh)
         (magit-post-refresh . diff-hl-magit-post-refresh)))

(provide 'init-vc)
;;; init-vc.el ends here
