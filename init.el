;;; init.el --- Vanilla Emacs config entry -*- lexical-binding: t; -*-

(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

(require 'init-core)
;; 后续模块随阶段推进逐个解注释:
(require 'init-ui)
(require 'init-completion)
(require 'init-editing)
(require 'init-nav)
(require 'init-vc)
(require 'init-lsp)
(require 'init-org)
(require 'init-latex)
(require 'init-langs)
(require 'init-octave)
(require 'init-chinese)
(require 'init-tools)

;; 收敛 GC(启动期在 early-init 抬高)
(add-hook 'emacs-startup-hook
          (lambda ()
            (setq gc-cons-threshold (* 64 1024 1024)
                  gc-cons-percentage 0.1)))

;; ===== 临时启动诊断(测完删):elpaca 队列就绪后打印总耗时与 GC 开销 =====
;; 结果看 *Messages*(C-h e)。init-time=init.el 跑完;GC 次数/秒占比大就说明还能优化。
;; (add-hook 'elpaca-after-init-hook
;;           (lambda ()
;;             (message "[diag] init-time=%s | GC=%d次 / %.2fs"
;;                      (emacs-init-time) gcs-done gc-elapsed))
;;           90)

;; custom 变量单独存,避免污染 init.el(内容见 Task 13 从 custom.el 迁入)
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(when (file-exists-p custom-file) (load custom-file))

;;; init.el ends here
