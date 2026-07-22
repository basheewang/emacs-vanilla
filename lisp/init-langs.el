;;; init-langs.el --- ESS/maxima/wolfram/csv/markdown/pandoc/rainbow -*- lexical-binding: t; -*-

;; 说明:Doom 里 web/javascript/json/yaml/lua 只靠 `:lang` 模块默认值,无任何自定义
;; 配置可迁移;主模式与 treesit 重映射已在 T7(init-lsp)处理,故本模块不重复引入这些包。
;; 这里只迁移「有实打实定制」的语言支持。

;; ==================== major-mode 重映射修正(源 config.el:874-876)====================
;; 关掉 mhtml-mode/html-mode → *-ts-mode 的自动重映射,消除启动告警:
;; "Couldn't find 'mhtml-ts-mode', falling back to 'mhtml-mode'"。
(setf (alist-get 'mhtml-mode major-mode-remap-alist) 'mhtml-mode)
(setf (alist-get 'html-mode  major-mode-remap-alist) 'html-mode)

;; ==================== rainbow-mode(源 config.el:756 / 917 / 1553)====================
;; 把 "#E66" / "red" 等颜色字符串按其真实颜色着色显示。
;; 源里散落三处:org-mode-hook(init-org 已用 fboundp 守卫等待本包)、`after! ess` 内
;; 挂 prog-mode-hook、emacs-lisp-mode-hook。用 ess 门控 prog-mode-hook 其实无意义
;; (着色与 R 是否加载无关),这里统一提到全局 prog-mode-hook(自然覆盖 elisp)。
(use-package rainbow-mode
  :hook (prog-mode . rainbow-mode))

;; ==================== rainbow-delimiters(源 config.el:1559-1582 + packages.el:267)====================
;; 按嵌套深度给括号着色。prog-mode 全局开;LaTeX-mode 也开(源同款)。
;; 注:treesit 主模式(js/ts/tsx-ts-mode)里,init-lsp 的 my/enable-rainbow-delimiters-for-ts
;; 会先从 treesit 高亮特性剔除 bracket/delimiter,让本包接管着色——两处配套,缺一则无效。
(use-package rainbow-delimiters
  :hook ((prog-mode  . rainbow-delimiters-mode)
         (LaTeX-mode . rainbow-delimiters-mode))
  :config
  (setq rainbow-delimiters-max-face-count 8
        rainbow-delimiters-outermost-only-face-count nil)
  ;; 源 1568-1582:Emacs 30 下深度 > max-face-count 会传入 nil depth 触发崩溃。
  ;; advice 把超限深度钳到 max-face-count,避免报错。
  (defun my-rainbow-delimiters-fix-nil-depth-a (orig-fun depth match loc)
    "Prevent `rainbow-delimiters' from crashing on extreme depths."
    (let ((max-faces (and (boundp 'rainbow-delimiters-max-face-count)
                          rainbow-delimiters-max-face-count)))
      (if (and max-faces (> depth max-faces))
          (funcall orig-fun max-faces match loc)
        (funcall orig-fun depth match loc))))
  (advice-add 'rainbow-delimiters-default-pick-face
              :around #'my-rainbow-delimiters-fix-nil-depth-a))

;; ==================== ESS(R 统计;源 config.el:915-1050)====================
;; R 操作符快捷插入(照抄源 tide-insert-* defun;顶层定义,便于键位符号解析)。
(defun tide-insert-pipe ()
  "Insert a %>%."
  (interactive)
  (unless (looking-back "%>%" nil)
    (just-one-space 1)
    (insert "%>% "))
  (newline-and-indent))
(defun tide-insert-in ()
  "Insert a %in%."
  (interactive)
  (unless (looking-back "%in%" nil)
    (just-one-space 1)
    (insert "%in% ")))
(defun tide-insert-plus ()
  "Insert a %+%."
  (interactive)
  (unless (looking-back "%+%" nil)
    (just-one-space 1)
    (insert "%+% ")))
(defun tide-insert-assign ()
  "Insert a <-."
  (interactive)
  (unless (looking-back "<-" nil)
    (just-one-space 1)
    (insert "<-")))
(defun tide-insert-base-pipe ()
  "Insert a |>."
  (interactive)
  (unless (looking-back "|>" nil)
    (just-one-space 1)
    (insert "|>")))

(use-package ess
  :mode ("\\.[rR]\\'" . ess-r-mode)
  :commands (R ess-r-mode)
  :config
  ;; 源 968:用 eglot 系诊断,不用 ess 自带 flymake(源里同处还设了 lsp-ui-doc-*,
  ;; T7 已改 eglot、lsp-ui 不复存在,那两行删除)。
  (setopt ess-use-flymake nil)
  ;; 源 974-979:Hadley Wickham R 风格缩进
  (setq ess-style 'RStudio
        ess-offset-continued 2
        ess-expression-offset 0
        comint-move-point-for-output t)
  ;; 源 983-995:R 高亮关键字(delimiters 交给 rainbow-delimiters,故不开)
  (setq ess-R-font-lock-keywords
        '((ess-R-fl-keyword:modifiers  . t)
          (ess-R-fl-keyword:fun-defs   . t)
          (ess-R-fl-keyword:keywords   . t)
          (ess-R-fl-keyword:assign-ops . t)
          (ess-R-fl-keyword:constants  . t)
          (ess-fl-keyword:fun-calls    . t)
          (ess-fl-keyword:numbers      . t)
          (ess-fl-keyword:operators    . t)
          (ess-fl-keyword:=            . t)
          (ess-R-fl-keyword:F&T        . t)
          (ess-R-fl-keyword:%op%       . t))))
;; 注:源 1001 的 set-popup-rule!(R 窗口靠左 0.38)已在 init-nav 用
;;     display-buffer-alist 复刻(常驻左侧窗,非 popper 底部弹窗),此处不处理。

;; 源 1023-1049:ESS 键位(map! → keymap-set)。ess-r-mode-map 与 inferior-ess-r-mode-map
;; 都由 ess-r-mode.el 提供,统一在其 feature 加载后绑定。
(with-eval-after-load 'ess-r-mode
  (dolist (map '(ess-r-mode-map inferior-ess-r-mode-map))
    (let ((m (symbol-value map)))
      (keymap-set m "_"      #'ess-insert-assign)
      (keymap-set m "C-c ."  #'tide-insert-pipe)
      (keymap-set m "C-c ,"  #'tide-insert-in)
      (keymap-set m "C-c /"  #'tide-insert-plus)
      (keymap-set m "C-c \\" #'tide-insert-base-pipe))))

;; ==================== Maxima / iMaxima(源 config.el:1752-1777 + packages.el:273)====================
;; sasanidas/maxima 同时提供 maxima-mode 与 imaxima(公式图片渲染)。
;; 该仓库已从 GitHub 迁到 GitLab(原 GitHub 地址 404),这里指向 GitLab——
;; 正是你 Doom 配置当年用的同一份源码(含 imaxima.el),仅换 host。
;; 运行期依赖:系统装有 maxima CAS,imaxima 另需 TeX/dvips 链路。
(use-package maxima
  :ensure (:host gitlab :repo "sasanidas/maxima")
  :mode (("\\.mac\\'" . maxima-mode)
         ("\\.max\\'" . maxima-mode))
  :commands (maxima maxima-mode)
  :config
  (setq maxima-display-buffer t))     ; 执行命令时自动弹交互窗口

(use-package imaxima
  :ensure nil                         ; 随上面的 maxima 仓库一并到 load-path,不单独安装
  :commands imaxima
  :config
  (setq imaxima-scale-factor 1.5)     ; 高分屏清晰度
  ;; 动态取当前主题的前景/背景色,让公式图片配色跟随主题
  (setq imaxima-fg-color (face-foreground 'default)
        imaxima-bg-color (face-background 'default))
  (setq imaxima-image-type 'png)
  (setq imaxima-print-tex-command nil)) ; 关掉编译回显噪音

;; ==================== Wolfram 语言(源 packages.el:196)====================
(use-package xah-wolfram-mode
  :ensure (:host github :repo "xahlee/xah-wolfram-mode")
  :mode (("\\.wl\\'"  . xah-wolfram-mode)
         ("\\.wls\\'" . xah-wolfram-mode))
  :commands xah-wolfram-mode)

;; ==================== CSV(源 packages.el:165)====================
(use-package csv-mode
  :mode "\\.csv\\'")

;; ==================== Markdown + Pandoc(源 config.el:1966-1972)====================
;; pandoc-mode 挂在 markdown-mode 上,故先装 markdown-mode。
;;
;; ── 预览用法 ─────────────────────────────────────────────────────────────
;; markdown-command 指定"md→HTML"的转换器(这里用 pandoc,GFM 风味 + 完整文档),
;; markdown-mode 内置的预览命令都靠它。零新包:
;;   C-c C-c l   markdown-live-preview-mode:右侧 eww 窗口实时渲染,保存即刷新;再按关闭
;;   C-c C-c v   markdown-preview:转一次并用 eww 打开(看完即走,不实时)
;; 注:eww 是文本级渲染——标题/列表/表格/链接 OK,但无 CSS 花样、不跑 JS、代码块无高亮。
;; 渲染任意 .html:M-x eww-open-file;或(若 Emacs 编译了 xwidgets,M-: (featurep
;; 'xwidget-internal) 返回 t)用 M-x xwidget-webkit-browse-url 输 file:///路径.html。
;;
;; ── 方案 C(备选,未启用):grip-mode = GitHub 一模一样的保真渲染 ─────────────
;; eww 只是近似。想要与 GitHub 网页完全一致(GFM 表格/任务列表/代码高亮/emoji),
;; 用 grip(GitHub 官方渲染,本地起服务)。慢 VM 上较重(常驻 Python + WebKit),
;; 按需再开启:
;;   Arch VM 里先装:pipx install grip   (或 pip install --user grip)
;;   然后加进 packages/config:
;;     (use-package grip-mode
;;       :hook ((markdown-mode gfm-mode org-mode) . grip-mode)
;;       :custom (grip-preview-use-webkit t))   ; t=xwidget 内嵌;nil=外部浏览器
;;   用 M-x grip-mode 切换。
;; ─────────────────────────────────────────────────────────────────────────
(use-package markdown-mode
  :mode (("\\.md\\'"       . markdown-mode)
         ("\\.markdown\\'" . markdown-mode))
  :custom
  ;; md→HTML 转换器:pandoc 转 GitHub 风味;--standalone 出完整文档(含 CSS),Chrome 才好看。
  ;; 注:eww/shr 不解析 CSS,带不带 --standalone 在 eww 里渲染一样;CSS 只对真浏览器有意义。
  (markdown-command "pandoc --from=gfm --to=html5 --standalone --metadata title=preview")
  :bind (:map markdown-mode-map
              ("C-c C-c G" . my/markdown-open-in-chrome))
  :config
  (defun my/markdown-open-in-chrome ()
    "导出当前 markdown 为同名 .html(带 pandoc 样式)并用 google-chrome-stable 打开.
与 C-c C-c l(eww 文本级实时预览)互补:这个走真浏览器,保真度=Chrome。
底层即 markdown-export-and-preview(默认 C-c C-c v),仅在本命令内把 browse-url 指向 chrome。"
    (interactive)
    (let ((browse-url-browser-function #'browse-url-generic)
          (browse-url-generic-program "google-chrome-stable"))
      (markdown-export-and-preview))))

;; ── live preview 导出的 HTML 改放 /tmp(而非源文件同目录)──
;; markdown-export 的输出文件名由 `markdown-export-file-name' 生成(默认=源文件同名 .html,
;; 同目录)。没有现成"输出目录"变量,给它加 :filter-return advice 把目录改到 /tmp 即可。
;; 注:.md 里用相对路径引用的本地图片会因基准目录改变而失效(纯文本内容无影响)。
(with-eval-after-load 'markdown-mode
  (setq markdown-live-preview-delete-export 'delete-on-destroy)  ; 关闭预览时删掉临时 HTML,别堆满 /tmp
  (define-advice markdown-export-file-name
      (:filter-return (name) redirect-to-tmp)
    "把导出的 HTML 丢到 /tmp,而非源文件目录."
    (when name
      (expand-file-name (file-name-nondirectory name) "/tmp"))))

;; ── marksman:markdown 的 LSP server(补全/跳转 wiki-链接与标题、断链诊断、TOC)──
;; 需先装二进制(非 elisp 包):
;;   Arch:paru -S marksman-bin  (预编译,免构建;或 yay -S marksman-bin)
;;   通用:从 github.com/artempyanykh/marksman/releases 取 marksman-linux-x64,
;;         chmod +x 后放进 PATH(如 ~/.local/bin);daemon 模式注意 PATH 可见性。
;; eglot 无内置注册,这里手动登记服务命令(marksman server)并让进 markdown 即启动。
;; 未装二进制时 eglot-ensure 会报 "cannot find program marksman"(仅提示,不影响编辑);
;; 装好后重开 .md 即生效。marksman 无格式化能力——存盘不格式化已由 init-lsp 的守卫处理。
(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs
               '((markdown-mode gfm-mode) . ("marksman" "server"))))
(add-hook 'markdown-mode-hook #'eglot-ensure)

;; ── 浏览器实时预览:编辑/保存即自动刷新 Chrome(impatient-mode + simple-httpd)──
;; 原理:simple-httpd 起本地 HTTP 服务,impatient-mode 把当前 buffer 经过滤器转成
;; HTML,通过长轮询推给浏览器 → Chrome 自动更新,无需手动刷新(file:// 做不到,故走
;; http)。过滤器直接复用 markdown-command(pandoc --standalone),带 CSS,Chrome 好看。
;; 慢 VM 注意:每次变更都会重跑一次 pandoc;卡的话就少敲多存,或临时关掉本模式。
;; simple-httpd(repo=skeeto/emacs-web-server)与 claude-code-ide 的依赖
;; web-server(repo=eschulte/emacs-web-server)仓库【同名】,elpaca 按 basename 建
;; source 目录会撞名、互相破坏。故 :repo 用 (远程 . 本地) cons 指定独立本地目录名
;; "simple-httpd" 避开冲突;并 :depth 1 + 简化 :files 规避 treeless 找不到主文件的问题。
(use-package simple-httpd
  :ensure (simple-httpd :host github
                        :repo ("skeeto/emacs-web-server" . "simple-httpd")
                        :depth 1 :files ("*.el"))
  :defer t)
(use-package impatient-mode :defer t)

(defun my/markdown-imp-filter (buffer)
  "impatient 过滤器:把 BUFFER 的 markdown 经 markdown-command 转成完整 HTML 输出."
  (princ
   (with-temp-buffer
     (let ((tmpname (buffer-name)))
       (set-buffer buffer)
       (set-buffer (markdown tmpname))     ; markdown-command(pandoc --standalone)→ 完整文档
       (buffer-string)))
   (current-buffer)))

(defun my/markdown-live-chrome ()
  "开启当前 markdown 的 Chrome 实时预览:起 httpd + impatient,并用 chrome 打开页面.
之后编辑/保存即自动刷新。再次运行本命令可重新聚焦/打开页面。停止:M-x impatient-mode 关闭。"
  (interactive)
  (unless (httpd-running-p) (httpd-start))
  (impatient-mode 1)
  (imp-set-user-filter #'my/markdown-imp-filter)
  (let ((browse-url-browser-function #'browse-url-generic)
        (browse-url-generic-program "google-chrome-stable"))
    (browse-url (format "http://localhost:%d/imp/live/%s/"
                        httpd-port (url-hexify-string (buffer-name))))))

(with-eval-after-load 'markdown-mode
  (keymap-set markdown-mode-map "C-c C-c L" #'my/markdown-live-chrome))  ; L=Live,自动刷新

(use-package pandoc-mode
  :hook ((markdown-mode . pandoc-mode)
         (pandoc-mode   . pandoc-load-default-settings))
  :config
  ;; 源 1968:~/.config/doom/pandoc → 改 vanilla 目录(pandoc 设置文件 T13 统一拷)
  (setq pandoc-data-dir (expand-file-name "pandoc" user-emacs-directory)))

(provide 'init-langs)
;;; init-langs.el ends here
