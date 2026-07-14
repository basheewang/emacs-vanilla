;;; init.el --- Vanilla Emacs config entry -*- lexical-binding: t; -*-

(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

(require 'init-core)
;; 后续模块随阶段推进逐个解注释:
;; (require 'init-ui)
;; (require 'init-completion)
;; (require 'init-editing)
;; (require 'init-nav)
;; (require 'init-vc)
;; (require 'init-lsp)
;; (require 'init-org)
;; (require 'init-latex)
;; (require 'init-langs)
;; (require 'init-chinese)
;; (require 'init-tools)

;; 收敛 GC(启动期在 early-init 抬高)
(add-hook 'emacs-startup-hook
          (lambda ()
            (setq gc-cons-threshold (* 64 1024 1024)
                  gc-cons-percentage 0.1)))

;; custom 变量单独存,避免污染 init.el(内容见 Task 13 从 custom.el 迁入)
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(when (file-exists-p custom-file) (load custom-file))

;;; init.el ends here
