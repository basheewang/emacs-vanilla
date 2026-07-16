;;; init-core.el --- elpaca bootstrap + base defaults -*- lexical-binding: t; -*-

;; ---------- elpaca 引导(官方标准片段 v0.12) ----------
(defvar elpaca-installer-version 0.12)
;; 把包仓库/构建产物收进 var/,保持根目录整洁(elpaca 官方支持自定义此目录)
(defvar elpaca-directory (expand-file-name "var/elpaca/" user-emacs-directory))
(defvar elpaca-builds-directory (expand-file-name "builds/" elpaca-directory))
(defvar elpaca-sources-directory (expand-file-name "sources/" elpaca-directory))
(defvar elpaca-order '(elpaca :repo "https://github.com/progfolio/elpaca.git"
                              :ref nil :depth 1 :inherit ignore
                              :files (:defaults "elpaca-test.el" (:exclude "extensions"))
                              :build (:not elpaca-activate)))
(let* ((repo  (expand-file-name "elpaca/" elpaca-sources-directory))
       (build (expand-file-name "elpaca/" elpaca-builds-directory))
       (order (cdr elpaca-order))
       (default-directory repo))
  (add-to-list 'load-path (if (file-exists-p build) build repo))
  (unless (file-exists-p repo)
    (make-directory repo t)
    (when (<= emacs-major-version 28) (require 'subr-x))
    (condition-case-unless-debug err
        (if-let* ((buffer (pop-to-buffer-same-window "*elpaca-bootstrap*"))
                  ((zerop (apply #'call-process `("git" nil ,buffer t "clone"
                                                  ,@(when-let* ((depth (plist-get order :depth)))
                                                      (list (format "--depth=%d" depth) "--no-single-branch"))
                                                  ,(plist-get order :repo) ,repo))))
                  ((zerop (call-process "git" nil buffer t "checkout"
                                        (or (plist-get order :ref) "--"))))
                  (emacs (concat invocation-directory invocation-name))
                  ((zerop (call-process emacs nil buffer nil "-Q" "-L" "." "--batch"
                                        "--eval" "(byte-recompile-directory \".\" 0 'force)")))
                  ((require 'elpaca))
                  ((elpaca-generate-autoloads "elpaca" repo)))
            (progn (message "%s" (buffer-string)) (kill-buffer buffer))
          (error "%s" (with-current-buffer buffer (buffer-string))))
      ((error) (warn "%s" err) (delete-directory repo 'recursive))))
  (unless (require 'elpaca-autoloads nil t)
    (require 'elpaca)
    (elpaca-generate-autoloads "elpaca" repo)
    (let ((load-source-file-function nil)) (load "./elpaca-autoloads"))))
(add-hook 'after-init-hook #'elpaca-process-queues)
(elpaca `(,@elpaca-order))

;; use-package 集成:所有 use-package 默认走 elpaca
(elpaca elpaca-use-package (elpaca-use-package-mode))
(setq use-package-always-ensure t)

;; ===== 临时启动诊断(测完删):记录每个 use-package 的 :init/:config/加载耗时 =====
;; 之后 M-x use-package-report,再按 S 按耗时排序。
;; (setq use-package-compute-statistics t)

;; no-littering:把状态文件收进 var/、配置数据收进 etc/,保持根目录整洁。
;; 必须在启用 savehist/recentf/save-place 等模式前 require,好让它先设好各文件路径。
(use-package no-littering :ensure t :demand t)

;; 阻塞等待 elpaca 队列就绪(elpaca / elpaca-use-package / no-littering),便于后续模块顺序 require。
(elpaca-wait)
(require 'no-littering)

;; ---------- track-changes 提前升级(为 copilot,见 init-tools)----------
;; Emacs 30 内置 track-changes 1.2,而 copilot 要 ≥1.4。若等到 init-tools 才装,
;; eglot 等更早的包会先把内置 1.2 require 进内存,elpaca 激活 1.4 时就会告警
;; "track-changes loaded before Elpaca activation",且本会话实际跑的仍是 1.2。
;; 故在此(任何用它的包之前)把它移出 elpaca 内置忽略名单、显式安装并 elpaca-wait 激活。
(setq elpaca-ignored-dependencies (delq 'track-changes elpaca-ignored-dependencies))
(elpaca track-changes)
(elpaca-wait)

;; auto-save 文件也塞进 var/(no-littering 已处理 auto-save-list、backups 关闭)
(setq auto-save-file-name-transforms
      `((".*" ,(no-littering-expand-var-file-name "auto-save/") t)))

;; ---------- 基础 defaults ----------
(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

(setq user-full-name "Bashee Wang"
      user-mail-address "bashee.wang@gmail.com")

(prefer-coding-system 'utf-8)
(set-default-coding-systems 'utf-8)
(set-language-environment "UTF-8")

(setq inhibit-startup-screen t
      initial-scratch-message nil     ; *scratch* 开局留白,不要那段注释提示
      ring-bell-function 'ignore
      use-short-answers t
      create-lockfiles nil
      make-backup-files nil)

(savehist-mode 1)
(recentf-mode 1)
(save-place-mode 1)
(global-auto-revert-mode 1)
(setq auto-revert-verbose nil
      global-auto-revert-non-file-buffers t)

;; ---------- 窗口几何记忆(源 config.el:81-111,doom-user-dir → user-emacs-directory)----------
(defvar my-saved-frame-file (expand-file-name ".frame-geometry" user-emacs-directory)
  "存放窗口状态的本地缓存文件.")

;; 1. 启动时:如果存在记录文件,读取并将其注入到初始化参数中
(when (file-exists-p my-saved-frame-file)
  (ignore-errors
    (with-temp-buffer
      (insert-file-contents my-saved-frame-file)
      (let ((geometry (read (current-buffer))))
        (setq initial-frame-alist (append geometry initial-frame-alist))
        (setq default-frame-alist (append geometry default-frame-alist))
        (when (display-graphic-p)
          (modify-frame-parameters (selected-frame) geometry))))))

;; 2. 退出时:抓取当前窗口的长宽/坐标/是否最大化,保存进缓存文件
(add-hook 'kill-emacs-hook
          (lambda ()
            (when (display-graphic-p)
              (with-temp-file my-saved-frame-file
                (prin1 `((width . ,(frame-parameter nil 'width))
                         (height . ,(frame-parameter nil 'height))
                         (top . ,(frame-parameter nil 'top))
                         (left . ,(frame-parameter nil 'left))
                         (fullscreen . ,(frame-parameter nil 'fullscreen)))
                       (current-buffer))))))

;; ---------- helper(源 config.el:323-327,原样迁移)----------
(defun merge-list-to-list (dst src)
  "Merges content of the 2nd list(SRC) with the 1st one(DST)."
  (set dst
       (append (eval dst) src)))

(provide 'init-core)
;;; init-core.el ends here
