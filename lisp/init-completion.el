;;; init-completion.el --- vertico stack + company stack -*- lexical-binding: t; -*-

;; ==================== minibuffer 补全 ====================
(use-package vertico
  :init (vertico-mode 1)
  :custom (vertico-cycle t))   ; 到头循环:第一项按 ↑ 跳到最后一项,末项按 ↓ 回到第一项

(use-package orderless
  :custom
  (completion-styles '(orderless basic))
  ;; 文件补全:orderless 放首位 → 永远先做子串/乱序模糊,任意片段都能中,不被前缀匹配遮蔽。
  ;; (风格按序尝试、首个有结果者胜出;basic 在前会把前缀命中的结果先抢走,orderless 便跑不到。)
  ;; 路径的 / 与 ~ 导航由 read-file-name 处理,与风格无关,依旧顺畅;partial-completion/basic
  ;; 留作兜底(极少触发)。代价:失去 /u/s/l→/usr/share/lib 这种多段缩写展开(冷门,可接受)。
  (completion-category-overrides '((file (styles orderless partial-completion basic)))))

(use-package marginalia
  :init (marginalia-mode 1))

;; compat 兜底:旧 compat(版本判断上限 < Emacs 32)会让 marginalia 发出垫片调用
;; `compat--seconds-to-string' 却不定义它 → void-function,C-x C-f/consult 列文件即崩。
;; Emacs 30+ 原生 `seconds-to-string' 已支持 EXPANDED/ABBREV 参数,直接别名过去。
;; fboundp 守卫:一旦 compat 更新到认识 32 的版本、自己定义了该垫片,这里就不插手。
(unless (fboundp 'compat--seconds-to-string)
  (defalias 'compat--seconds-to-string #'seconds-to-string))

(use-package nerd-icons-completion
  :after marginalia
  :config
  (nerd-icons-completion-mode 1)
  (add-hook 'marginalia-mode-hook #'nerd-icons-completion-marginalia-setup))

;; vertico 走 childframe(居中浮窗;-nw 终端下自动退回普通底部 minibuffer)
(use-package vertico-posframe
  :after vertico
  :init (vertico-posframe-mode 1)
  :custom
  (vertico-posframe-poshandler #'posframe-poshandler-frame-center)
  (vertico-posframe-border-width 2)
  (vertico-posframe-parameters '((left-fringe . 8) (right-fringe . 8))))

(use-package consult)
(use-package embark)
(use-package embark-consult :after (embark consult))

;; ==================== consult-dir:目录跳转 + zoxide 源 ====================
;; consult-dir 在 minibuffer 里切 default-directory;把 zoxide(frecency 目录库)
;; 接成一个 narrow=?z 的 source——用它可按"最常用/最近用"跳到历史目录。
;; 分工:consult-dir 只【读】zoxide 库;下面的 my/zoxide-add-directory 负责【喂】库。
;; 前提:系统装了 zoxide 二进制(:enabled 用 executable-find 兜底,没装则该源自动隐身)。
(use-package consult-dir
  :bind (("C-x C-d" . consult-dir)                    ; 全局:选目录并切换 default-directory
         :map vertico-map
         ("C-x C-d" . consult-dir)                    ; 在 C-x C-f 等 minibuffer 里就地切目录
         ("C-x C-j" . consult-dir-jump-file))         ; 选中目录后在其下 find-file
  :config
  (defvar consult-dir--source-zoxide
    `(:name     "Zoxide"
      :narrow   ?z
      :category file
      :face     consult-file
      :enabled  ,(lambda () (executable-find "zoxide"))
      ;; :items 是 lambda,每次唤起 consult-dir 才求值 → 实时查库,不固化。
      :items    ,(lambda ()
                   (split-string
                    (string-trim
                     (shell-command-to-string "zoxide query --list"))
                    "[\r\n]+" t)))                    ; 按 \r\n 切,兼容 Windows cmdproxy 的 CRLF
    "Zoxide directory source for `consult-dir'.")
  (add-to-list 'consult-dir-sources 'consult-dir--source-zoxide t))

;; -------- 喂 zoxide 库:打开文件 / 进 dired 时把目录 add 进去 --------
;; call-process 的 DESTINATION=0 → 异步、丢弃输出、立即返回(fork 一个小 Go 二进制,开销 ~ms,可忽略)。
;; 跳过 TRAMP 远程目录(zoxide add 远程路径无意义);系统没装 zoxide 时静默跳过。
(defun my/zoxide-add-directory ()
  "Add `default-directory' to the zoxide database (async, fire-and-forget)."
  (when (and (executable-find "zoxide")
             default-directory
             (not (file-remote-p default-directory)))
    (call-process "zoxide" nil 0 nil "add"
                  (expand-file-name default-directory))))
(add-hook 'find-file-hook  #'my/zoxide-add-directory)
(add-hook 'dired-mode-hook #'my/zoxide-add-directory)

;; -------- consult 自定义 defun(源 config.el:192-196, 1605-1630)--------
(defun my/consult-line-all-buffers ()
  "Search lines across ALL buffers (not just the current project)."
  (interactive)
  (let ((current-prefix-arg '(4)))          ; 等价于按了 C-u
    (call-interactively #'consult-line-multi)))

(defun consult-line-with-region ()
  "Get matched line for the selected string in current buffer."
  (interactive)
  (if (use-region-p)
      (let ((text (buffer-substring-no-properties
                   (region-beginning)
                   (region-end))))
        (deactivate-mark)
        (consult-line text))
    (consult-line)))

(defun my-consult-ripgrep-at-point ()
  "在当前 Project 根目录下,搜索光标下的单词."
  (interactive)
  (let ((default-directory (or (when-let* ((pr (project-current)))
                                 (project-root pr))
                               default-directory))
        (word (thing-at-point 'symbol t)))    ; 获取光标下的单词
    (consult-ripgrep nil (if word (regexp-quote word) nil))))

(defun my-consult-ripgrep-current-dir-at-point ()
  "只在【当前文件所在目录】下,搜索光标下的单词(不递归整个 Project)."
  (interactive)
  ;; buffer 没关联文件(如 *scratch*)时回退到 default-directory。
  (let ((default-directory (if buffer-file-name
                               (file-name-directory buffer-file-name)
                             default-directory))
        (word (thing-at-point 'symbol t)))
    ;; consult-ripgrep 第一参传目录 → 直接锁定搜索根,绕过 project 探测。
    (consult-ripgrep default-directory (if word (regexp-quote word) nil))))

(defun my/consult-fd-strict ()
  "consult-fd 去掉全局 consult-fd-args 里的 -i -u:区分大小写、尊重 .gitignore、不含隐藏文件。
默认 consult-fd(M-s f)带 -i(忽略大小写)-u(--no-ignore --hidden)。透传 fd 选项要【直接】
写在模式后,【不要】加 ` -- '—— ` -- ' 是\"后面按字面搜\"的转义,会把 flag 当成搜索词:
    pattern -- -i -u   → not work(-i -u 被当字面串,搜不到)
    pattern -i -u      → works(-i -u 透传给 fd)
但 -u 是纯累加、fd 无反向 flag,内联加什么都取消不掉;要真去掉 -u 只能换 args,
故有本命令 let-绑一份干净 consult-fd-args。C-u 仍可先问目录."
  (interactive)
  (let ((consult-fd-args
         (concat (if (executable-find "fdfind") "fdfind" "fd")
                 " --color=never")))
    (call-interactively #'consult-fd)))

(with-eval-after-load 'consult
  ;; 源 config.el:1617-1623:去掉 -p,保留 -i(忽略大小写)
  (setq consult-fd-args
        (if (executable-find "fdfind")
            "fdfind --color=never -i -u"
          "fd --color=never -i -u")))

;; -------- 异步搜索触发阈值:含汉字降到 2,纯英文仍要 3 --------
;; 判汉字直接用 Unicode 码位区间(不用 `\cc' category——因构建而异,常匹配不到汉字):
;;   一-鿿 中日韩统一表意主区(绝大多数汉字);㐀-䶿 扩展 A。
(defconst my/cjk-regexp "[㐀-䶿一-鿿]"
  "匹配任意汉字(CJK 主区 + 扩展 A)的正则.")

;; 关键:consult--async-min-input 在【构建管线那一刻】就把 consult-async-min-input
;; 的值固化进闭包了(它内部 `(setq min-input (or min-input consult-async-min-input))`),
;; 之后再改全局变量它不看。所以必须 :override 整个函数,把阈值改成在闭包里、
;; 按【当前输入 action】实时判断:含汉字→2,否则→默认(3)。
(with-eval-after-load 'consult
  (defun my/consult--async-min-input (&optional min-input)
    "替换 `consult--async-min-input':含汉字时阈值降为 2,其余沿用 MIN-INPUT(默认 3)."
    (lambda (sink)
      (lambda (action)
        (if (and (stringp action)
                 (< (length action)
                    (if (string-match-p my/cjk-regexp action)
                        2
                      (or min-input consult-async-min-input))))
            (funcall sink 'cancel)   ; 太短 → 丢弃,不搜
          (funcall sink action)))))
  (advice-add 'consult--async-min-input :override #'my/consult--async-min-input))

;; -------- consult 键位(源 config.el:186-209, 1615, 1635;全部 keymap-global-set)--------
(keymap-global-set "M-s r" #'consult-ripgrep)
(keymap-global-set "M-s f" #'consult-fd)               ; 宽松版:带默认 -i -u
(keymap-global-set "M-s F" #'my/consult-fd-strict)     ; 严格版:去掉 -i -u
(keymap-global-set "M-s l" #'consult-line)          ; 极速单文件内搜索
(keymap-global-set "M-s L" #'consult-locate)
(keymap-global-set "M-s B" #'my/consult-line-all-buffers)  ; 全部 buffer
(keymap-global-set "M-s b" #'consult-line-multi)           ; 当前 project 的 buffer
(keymap-global-set "M-s d" #'my-consult-ripgrep-at-point)  ; 光标下单词(整个 project)
(keymap-global-set "M-s D" #'my-consult-ripgrep-current-dir-at-point)  ; 光标下单词(仅当前文件目录)
(keymap-global-set "M-g i" #'consult-imenu)               ; 函数/标题大纲跳转
(keymap-global-set "M-g m" #'consult-flymake)             ; 诊断(eglot 走 flymake)
(keymap-global-set "M-y"   #'consult-yank-pop)            ; 剪贴板历史可视化
(keymap-global-set "C-x m" #'consult-buffer)             ; 整合最近文件与 buffer
(keymap-global-set "C-c *" #'consult-line-with-region)
(keymap-global-set "C-;"   #'embark-act)                 ; Doom 默认 embark 键(仅 GUI 可用)
(keymap-global-set "C-c ;" #'embark-act)                 ; 终端友好版:TTY 传不了 C-;,用 C-c ; 兜底
;; 注:M-g x(旧 consult-lsp-diagnostics)已剔除;M-g f(consult-flycheck)移至 T7 与 flycheck 一起。

;; -------- 仿 Doom SPC f P:在 vanilla 配置目录下递归选文件打开 --------
(defun my/find-file-in-config ()
  "在 `user-emacs-directory' 下递归选文件打开(仿 Doom SPC f P).
局部覆盖 `consult-fd-args':去掉全局的 -u(--no-ignore --hidden),
并显式 --exclude var(elpaca/eln-cache 构建产物)与 .git,只见配置源文件."
  (interactive)
  (let ((consult-fd-args
         (concat (if (executable-find "fdfind") "fdfind" "fd")
                 " --color=never -i --hidden --exclude .git --exclude var")))
    (if (fboundp 'consult-fd)
        (consult-fd user-emacs-directory)
      (let ((default-directory user-emacs-directory))
        (call-interactively #'find-file)))))
(keymap-global-set "C-c f P" #'my/find-file-in-config)
;; prog-mode-map 里 C-c f 已是 treesit-fold 前缀(init-lsp),会遮蔽全局同前缀 → 补一份。
(keymap-set prog-mode-map "C-c f P" #'my/find-file-in-config)

;; -------- consult-ripgrep:搜索历史 + 参数/过滤语法(备忘)--------
;;
;; 【搜索历史】consult 的 grep/git-grep/ripgrep 共用历史变量 `consult--grep-history`。
;;   · 当场复用:在搜索框里 M-p / M-n 上下翻历史;停在最前端时 M-n 插入光标处的词。
;;   · 浏览全部:M-r → `consult-history`(下面绑的),用 vertico 列出历史任选。
;;   · 跨重启:历史默认不保存,靠 savehist 持久化(下面 add 到 savehist-additional-variables)。
;;     (consult-find/fd 的历史是另一个变量 `consult--find-history`。)
;;
;; 【两段式输入】异步搜索输入以 `#` 分隔(consult-async-split-style = perl):
;;       <给 ripgrep 的模式>#<结果回来后在 Emacs 内二次过滤>
;;   `#` 前 → 真正交给 rg 的正则;`#` 后 → 用 orderless 再筛(空格分隔 = AND)。
;;   例:love#test  →  rg 搜 love,结果里只留含 test 的行。
;;
;; 【透传 rg 参数】rg 选项直接跟在模式后面写即可(consult 自动把 `-` 开头的 token 认作选项),
;;   【不要】加 ` -- `!  ` -- ` 是"转义:后面的是搜索词"(用于搜索词本身以 - 开头时,
;;   如 `#-v -- foo`),误用会把 rg 参数当成关键词去搜(0 结果)。只搜某类文件:
;;       love -g *.el             ← glob 限定扩展名(最稳,一定生效;官方示例即此形)
;;       love --glob=*.el         ← 等价长写法
;;       love -g "*.{el,el.gz}"   ← 多扩展名
;;   组合:love -g *.el#defun     ← 在所有 .el 里搜 love,第二个 # 后是 Emacs 侧 orderless 过滤。
;;   其它常用 flag:-i 忽略大小写、-w 整词、--hidden 含隐藏文件、-v 反向匹配。
;;   C-u M-x consult-ripgrep 会先问在哪个目录搜(默认 project root)。
;;   相关变量:consult-async-min-input(默认 3,输够几字符才开搜)、consult-async-split-style。
(keymap-set minibuffer-local-map "M-r" #'consult-history)  ; 替换原生 previous-matching-history-element
(with-eval-after-load 'savehist
  (add-to-list 'savehist-additional-variables 'consult--grep-history)   ; ripgrep/grep/git-grep 搜索历史
  (add-to-list 'savehist-additional-variables 'consult--find-history))  ; find/fd 历史

;; ==================== 代码补全:company ====================
(use-package company
  :init
  (setq company-global-modes '(not dired-mode))   ; 文件管理器里不要 company(否则抢 TAB 等键)
  (global-company-mode 1)
  :config
  ;; 源 config.el:358-369
  (company-tng-mode)                          ; TNG:Tab-and-Go,TAB 选中并虚拟上屏
  (setq company-idle-delay 0.1
        company-minimum-prefix-length 2
        company-selection-wrap-around t
        company-require-match 'never
        company-show-quick-access t           ; 候选项旁显示 1-0 数字快捷键
        company-tooltip-limit 12)
  ;; company-ispell 用的英文词典(源 config.el:131 的 english-words.txt,路径改 vanilla 目录)。
  ;; 需把 english-words.txt 拷到 ~/.config/emacs-vanilla/(资源文件,T13 统一处理)。
  (setq company-ispell-dictionary
        (expand-file-name "english-words.txt" user-emacs-directory))
  ;; 源 config.el:377:C-j 显式强制上屏当前选中
  (keymap-set company-active-map "C-j" #'company-complete-selection))

;; 散文缓冲区(text/org/markdown 均派生自 text-mode)追加 company-ispell 后端,
;; 让 english-words.txt 词典进入候选。分号 :separate 让各后端分组不互相淹没。
(defun my/company-prose-backends ()
  "Enable english-words dictionary completion in prose buffers."
  (setq-local company-backends
              '((company-capf company-dabbrev company-ispell :separate))))
(add-hook 'text-mode-hook #'my/company-prose-backends)

(use-package company-box
  :hook (company-mode . company-box-mode)
  :config
  (setq company-box-doc-delay 0.5))           ; 源 386:停留 0.5 秒弹文档侧栏

;; 选中项配色(源 config.el:389-396,custom-set-faces! → custom-set-faces)
(custom-set-faces
 '(company-tooltip-selection ((t (:background "#FFCCCC" :foreground "#000000" :weight bold))))
 '(company-tooltip-common-selection ((t (:foreground "#D32F2F" :weight bold)))))

;; ==================== cape(源 config.el:1429-1451)====================
(use-package cape
  :defer t
  :init
  ;; cape-file:字符串里输入 / 或 ~/ 时自动补全文件路径(刚需)
  ;; 注:cape-dabbrev 源里故意注释(与 company-dabbrev 重复),此处不加
  (add-to-list 'completion-at-point-functions #'cape-file)
  ;; 只在 Emacs Lisp 里启用符号 / block 补全(buffer-local)
  (add-hook 'emacs-lisp-mode-hook
            (lambda ()
              (add-hook 'completion-at-point-functions #'cape-elisp-symbol nil t)
              (add-hook 'completion-at-point-functions #'cape-elisp-block nil t)))
  ;; 只在 LaTeX 里挂 tex 补全(buffer-local)
  (add-hook 'latex-mode-hook
            (lambda ()
              (add-hook 'completion-at-point-functions #'cape-tex nil t))))

(provide 'init-completion)
;;; init-completion.el ends here
