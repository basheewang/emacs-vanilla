;;; init-nav.el --- project, dired/dirvish, ibuffer, which-key, avy -*- lexical-binding: t; -*-

;; ==================== project.el(替代 doom-project-root/projectile)====================
;; ----------------------------------------------------------------------------
;; 打开/使用项目的正确姿势(备忘)
;; ----------------------------------------------------------------------------
;; project.el 靠 VCS 根(.git)识别项目,但只在【已知列表】(project-list-file,
;; no-littering 收在 var/…/projects)里的项目间切换。先让 repo 入库,再 C-x p p。
;;
;; 让 repo 入库的三种方式:
;;   · 单个新 repo:C-x C-f 打开该 repo 里任意文件 → 自动上溯 .git 记住它
;;   · 批量注册  :M-x project-remember-projects-under 输 ~/code(repo 的父目录)
;;   · 直接指定  :C-x p p 时在 minibuffer 选/输目录路径
;;   · 移除      :M-x project-forget-project / project-forget-projects-under
;;
;; 日常操作(C-x p 前缀 = project-prefix-map;★ 为本配置改过的项):
;;   C-x p p   project-switch-project     选项目→弹动作菜单(内容=project-switch-commands)
;;   C-x p f   project-find-file          项目内模糊找文件(最常用)
;;   C-x p d   project-find-dir / dired
;;   C-x p D   project-dired              开项目根 dired(dirvish 接管)
;;   C-x p g   consult-ripgrep         ★ 项目内正则搜(实时预览);原 project-find-regexp
;;   C-x p b   consult-project-buffer  ★ 项目 buffer + 最近文件;原 project-switch-to-buffer
;;   C-x p r   project-query-replace-regexp
;;   C-x p c   my/project-compile      ★ 按项目类型智能编译;覆盖 project-compile
;;   C-x p t   my/project-test         ★ 按项目类型跑测试
;;   C-x p u   my/project-run          ★ 按项目类型运行(u = rUn)
;;   C-x p e   project-eshell
;;   C-x p m   ghostel                 ★ init-tools 里加(project-prefix-map "m")
;;
;; 典型流程:首次 C-x C-f 开该 repo 任一文件(入库)→ 之后 C-x p p 选它 →
;;           菜单按 f 找文件 / g ripgrep / m 开终端。前提:系统装了 rg。
;; ----------------------------------------------------------------------------
(require 'project)

;; -------- consult 强化 project.el --------
;; consult-ripgrep/consult-project-buffer 会用 consult-project-function 自动锁定到
;; 当前项目根,故直接接进 project-prefix-map 即为项目范围搜索/切 buffer。
;;   C-x p g → consult-ripgrep(实时、跳转预览)取代 project-find-regexp
;;   C-x p b → consult-project-buffer(项目 buffer + 最近文件)取代 project-switch-to-buffer
(keymap-set project-prefix-map "g" #'consult-ripgrep)
(keymap-set project-prefix-map "b" #'consult-project-buffer)
;; C-x p p 选完项目后的动作菜单同步:grep 换 consult 版,追加"项目 buffer"项。
;; (放行 init-tools 里 ghostel 的 add-to-list —— 那在本模块之后 append,互不冲突)
(let ((cell (assq 'project-find-regexp project-switch-commands)))
  (when cell (setcar cell 'consult-ripgrep) (setcar (cdr cell) "Ripgrep")))
(add-to-list 'project-switch-commands '(consult-project-buffer "Project buffer") t)

;; -------- 轻量"项目类型感知"编译/测试/运行(补 project.el 唯一明显缺口)--------
;; 按项目根的标记文件判定类型,取对应命令,在项目根跑 `compile'(命令可在
;; minibuffer 里现改,比如临时加个测试过滤)。要支持新语言就往下表加一条即可;
;; 命中多条时按表序取第一条。这是 projectile 的 compile/test/run 能力的极简替身。
(defvar my/project-command-alist
  ;; (根标记文件 . (:compile CMD :test CMD :run CMD));CMD 为 nil 表示该任务留空待输
  '(("Cargo.toml"     . (:compile "cargo build"        :test "cargo test"           :run "cargo run"))
    ("go.mod"         . (:compile "go build ./..."     :test "go test ./..."        :run "go run ."))
    ("package.json"   . (:compile "npm run build"      :test "npm test"             :run "npm start"))
    ("pyproject.toml" . (:compile nil                  :test "pytest"               :run nil))
    ("CMakeLists.txt" . (:compile "cmake --build build" :test "ctest --test-dir build" :run nil))
    ("Makefile"       . (:compile "make"               :test "make test"            :run "make run")))
  "项目根标记文件 → 各任务(:compile/:test/:run)默认命令.")

(defun my/project--command (task)
  "返回当前项目 TASK(:compile/:test/:run)的默认命令;未命中返回 nil."
  (let* ((root (project-root (project-current t)))
         (hit (seq-find (lambda (pair)
                          (file-exists-p (expand-file-name (car pair) root)))
                        my/project-command-alist)))
    (and hit (plist-get (cdr hit) task))))

(defun my/project-run-task (task)
  "在项目根按类型跑 TASK;命令预填后可在 minibuffer 里改."
  (let ((default-directory (project-root (project-current t))))
    (compile (read-shell-command (format "%s: " (substring (symbol-name task) 1))
                                 (my/project--command task)))))

(defun my/project-compile () "按项目类型编译." (interactive) (my/project-run-task :compile))
(defun my/project-test    () "按项目类型跑测试." (interactive) (my/project-run-task :test))
(defun my/project-run     () "按项目类型运行." (interactive) (my/project-run-task :run))

(keymap-set project-prefix-map "c" #'my/project-compile)  ; 覆盖 project-compile:智能编译
(keymap-set project-prefix-map "t" #'my/project-test)     ; 跑测试
(keymap-set project-prefix-map "u" #'my/project-run)      ; 运行(u = rUn,避开已占键)

;; ==================== nerd-icons 图标基座 ====================
(use-package nerd-icons)   ; 提供 nerd-icons-insert(C-x 8 n)及 dired/ibuffer 图标

;; ==================== which-key(Emacs 30 内置)====================
(which-key-mode 1)
(with-eval-after-load 'which-key
  (setq which-key-use-C-h-commands t))     ; 源 config.el:1376-1377

;; ==================== dired + dirvish(带 nerd 图标 + 预览)====================
;; 本配置改过/新增的键位(★=自定义命令;其余沿用 dired/dirvish 默认):
;;   r     wdired-change-to-wdired-mode   进 wdired 直接改文件名
;;   V   ★ my/dired-open-as-archive       以 archive-mode 当压缩包打开(epub/zip:列目录/RET看/E解出)
;;   M-t   dirvish-layout-toggle          切右侧预览
;;   s     dirvish-quicksort              排序(name/size/time/ext)
;;   TAB   dirvish-subtree-toggle         展开/折叠子目录树
;;   z   ★ my/dired-du-at-point           du -sh 算光标处递归大小
;;   N     dirvish-narrow                 实时正则过滤(空格 AND);g 复原
;;   M-]   dirvish-setup-menu             属性/布局菜单
(with-eval-after-load 'dired
  (keymap-set dired-mode-map "r" #'wdired-change-to-wdired-mode)   ; 源 1021-1022:r 进 wdired
  (setq dired-listing-switches "-alh --group-directories-first"    ; 人类可读大小、目录置顶
        dired-dwim-target t                                        ; 双栏时默认拷到另一窗
        dired-auto-revert-buffer t                                 ; 进入即自动刷新
        dired-kill-when-opening-new-dired-buffer t)                ; 不堆积 dired buffer
  ;; EPUB 本质是 zip,但 nov 把 .epub 抢进 auto-mode-alist → dired RET 直接进阅读模式。
  ;; V:以内置 archive-mode 当压缩包打开(列目录、RET 看单文件、E 解出)。
  ;; find-file-literally 文档保证"无论文件名一律 Fundamental mode + 二进制无转换读入",
  ;; 是唯一能真正绕过 auto-mode-alist 的入口(find-file-noselect 的 RAWFILE 不阻止 auto-mode,
  ;; 会仍被 nov 拦);读进来后手动切 archive-mode,它按 PK 头自动识别 zip。
  (defun my/dired-open-as-archive ()
    "把光标处文件(如 .epub)以 `archive-mode' 当压缩包打开,绕过 nov 的 auto-mode。"
    (interactive)
    (find-file-literally (dired-get-file-for-visit))
    (archive-mode)))

;; dired-omit-mode(来自内置 dired-x):进入 dired 即隐藏"无趣"文件。
;; 挂到 dired-mode-hook 会顺带把 dired-x 自动加载进来。默认只藏 .#lock/自动保存及 . .. ;
;; 下面扩到把所有点开头文件也藏起来(保留 . .. 由 ls 处理);C-x M-o 可临时切显隐。
(add-hook 'dired-mode-hook #'dired-omit-mode)
(with-eval-after-load 'dired-x
  (setq dired-omit-files (concat dired-omit-files "\\|\\`[.].+\\'"))
  ;; dired-x 加载时把 V 绑成 dired-do-run-mail,晚于上面的 dired 块 → 覆盖我的绑定。
  ;; 故把 V(以 archive-mode 打开 epub/zip)重绑放在这里,压过 dired-x 的默认。
  (keymap-set dired-mode-map "V" #'my/dired-open-as-archive))

(use-package dirvish
  :init (dirvish-override-dired-mode)
  :custom
  ;; nerd 图标 / 折叠单子目录 / 子树箭头 / git 状态
  ;; (权限、时间、大小交给下面的 ls 详情列,不用 file-size 属性,避免重复)
  (dirvish-attributes '(nerd-icons collapse subtree-state vc-state))
  :config
  (setq dirvish-default-layout '(0 0 0.5)                       ; 预览布局:主栏 + 右 50%
        dirvish-hide-details nil)                              ; 显示 ls 详情列:权限/时间/大小
  (defun my/dired-du-at-point ()
    "用 du -sh 显示光标处文件/目录的递归大小."
    (interactive)
    (let ((file (dired-get-filename nil t)))
      (if file
          (message "%s" (string-trim
                         (shell-command-to-string
                          (format "du -sh %s" (shell-quote-argument file)))))
        (user-error "光标处没有文件"))))
  (keymap-set dirvish-mode-map "M-s" nil)                      ; 源 1783:放行 M-s 给全局搜索
  (keymap-set dirvish-mode-map "M-]" #'dirvish-setup-menu)     ; 源 1787
  (keymap-set dirvish-mode-map "M-t" #'dirvish-layout-toggle)  ; M-t 切换右侧预览
  (keymap-set dirvish-mode-map "s" #'dirvish-quicksort)        ; s:多种排序(name/size/time/ext)
  (keymap-set dirvish-mode-map "TAB" #'dirvish-subtree-toggle) ; TAB:展开/折叠子目录树
  (keymap-set dirvish-mode-map "z" #'my/dired-du-at-point)     ; z:算光标处文件夹递归大小
  (keymap-set dirvish-mode-map "N" #'dirvish-narrow))          ; N:实时正则过滤(空格分词 AND);g 复原

;; ==================== ibuffer 分组 + nerd-icons(源 config.el:265-319)====================
(keymap-global-set "C-x C-b" #'ibuffer)

(with-eval-after-load 'ibuffer
  (setq ibuffer-formats
        '((mark modified read-only " "
           (name 30 30 :left :elide)     ; 源:30(默认 18 加宽)
           " "
           (size 9 -1 :right)
           " "
           (mode 16 16 :left :elide)
           " " filename-and-process)
          (mark " "
                (name 16 -1)
                " " filename)))
  (require 'ibuf-ext)
  (setq ibuffer-saved-filter-groups
        '(("Default"
           ;; 1. Git:必须排在 Emacs Config 之前——magit buffer 的 default-directory
           ;;    就是被管理的仓库(常= 配置目录),否则会被下面 filename 规则先捞走。
           ("Magit" (or (mode . magit-status-mode)
                        (mode . magit-diff-mode)
                        (mode . magit-process-mode)
                        (mode . magit-log-mode)
                        (mode . magit-revision-mode)
                        (name . "^magit")))
           ;; 2. 核心配置文件(路径改为 vanilla 配置目录)
           ("Emacs Config" (filename . ".config/emacs-vanilla"))
           ;; 3. 前端/Web 框架开发
           ("Docusaurus" (or (filename . "website")
                             (mode . typescript-mode)
                             (mode . js-mode)))
           ;; 4. 语言与工具
           ("LaTeX Docs" (mode . latex-mode))
           ("C/C++" (or (mode . c-mode) (mode . c++-mode)))
           ;; 5. 目录
           ("Dired" (mode . dired-mode))
           ;; 6. 图片:所有以 image-mode 打开的图(png/jpg/svg/gif…)
           ("Images" (mode . image-mode))
           ;; 7. 兜底:笔记类。md(markdown-mode/gfm-mode)与 org 同归此类
           ("Org/Notes" (or (mode . org-mode)
                            (mode . markdown-mode)
                            (mode . gfm-mode))))))
  ;; 启动时强制加载这套分组
  (add-hook 'ibuffer-mode-hook
            (lambda ()
              (ibuffer-switch-to-saved-filter-groups "Default"))))

(use-package nerd-icons-ibuffer
  :after ibuffer
  :config
  (add-hook 'ibuffer-mode-hook #'nerd-icons-ibuffer-mode))

;; ==================== avy(源 config.el:219)====================
(use-package avy
  :init (keymap-global-set "C-c h" #'avy-goto-char))

;; ==================== popper:弹窗窗口管理(替代 Doom :ui popup 模块)====================
;; Doom 的 popup 模块把 *Help*/*compilation*/*Warnings*/REPL 等临时缓冲区收进受管
;; 弹窗、一键开合。vanilla 用 popper 复刻:把这些缓冲区标记为 popup(底部弹出),
;;   C-`   开/合最近弹窗     M-`  在多个弹窗间循环     C-M-`  切换当前窗是否算弹窗
;; 注:C-` 用的是反引号(grave),与输入法切换键 C-\(反斜杠)不冲突。
(use-package popper
  :bind (("C-`"   . popper-toggle)
         ("M-`"   . popper-cycle)
         ("C-M-`" . popper-toggle-type))
  :init
  (setq popper-reference-buffers
        '("\\*Messages\\*"
          "\\*Warnings\\*"
          "\\*Compile-Log\\*"
          "\\*Async Shell Command\\*"
          "Output\\*$"                      ; *Shell Command Output* 等以 Output* 结尾者
          help-mode
          compilation-mode
          flymake-diagnostics-buffer-mode
          "^\\*eldoc"
          "\\*xref\\*"
          "\\*vterm\\*"))
  (popper-mode 1)
  (popper-echo-mode 1))                      ; echo area 提示当前有哪些弹窗

;; C-x 1 默认拒绝对 side window 操作:popper 把 *Messages*/*Help*/*Warnings* 等放进底部
;; side window,在这些窗里按 C-x 1 就报 "Cannot make side window the only window"。
;; 包一层——绑定时把 `ignore-window-parameters' 置 t,无视 window-side 参数,把当前窗
;; 直接升格为唯一全屏窗。对普通(非 side)窗行为完全不变。
(defun my/delete-other-windows-force ()
  "像 `delete-other-windows',但当前即使是 side window(如 popper 弹窗)也照样放大."
  (interactive)
  (let ((ignore-window-parameters t))
    (delete-other-windows)))
(keymap-global-set "C-x 1" #'my/delete-other-windows-force)

;; -------- ESS R 控制台:靠左常驻 0.38 宽(源 config.el:1001 set-popup-rule! 的复刻)--------
;; 原 Doom 规则 :side 'left :size 0.38 :select nil :ttl nil :quit nil。R 进程窗是
;; 「常驻侧窗」而非底部临时弹窗,故不交给 popper,用 display-buffer-alist 精确复刻:
;; 靠左侧窗、占 0.38 宽、不抢焦点(display-buffer 默认就不 select,对应 :select nil)。
(add-to-list 'display-buffer-alist
             '("^\\*R.*\\*$"
               (display-buffer-in-side-window)
               (side . left)
               (slot . 0)
               (window-width . 0.38)))

(provide 'init-nav)
;;; init-nav.el ends here
