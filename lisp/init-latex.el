;;; init-latex.el --- AUCTeX + cdlatex + math-delimiters + asy -*- lexical-binding: t; -*-

;; ==================== AUCTeX(源 config.el:1266 `after! latex`)====================
;; AUCTeX 是出了名难装的包:GNU ELPA 版本已改为「源码构建」而非简单拷贝 .el。
;; 下面是官方手册 / elpaca 社区一致公认的构建 recipe(autogen → configure → make)。
;; ★ VM 前置依赖(缺任一,elpaca 首次构建必失败):
;;     base-devel(make/autoconf/automake)、texinfo(makeinfo)、texlive(已装)。
;;     pacman -S --needed base-devel texinfo
;; ★ 首次 `M-x elpaca-...` 或启动会跑一次编译,VM 上偏慢(一次性,之后走缓存)。
;; use-package 名用 tex(主 feature 是 tex.el),:ensure 里 elpaca 包名才是 auctex。
(use-package tex
  :ensure (auctex
           :pre-build (("./autogen.sh")
                       ("./configure" "--without-texmf-dir"
                        "--with-packagelispdir=./" "--with-packagedatadir=./")
                       ("make"))
           :build (:not elpaca--compile-info)   ; make 已编译,禁 elpaca 再编 info
           :files ("*.el" "doc/*.info*" "etc" "images" "latex" "style")
           :version (lambda (_) (require 'tex-site) AUCTeX-version))
  ;; 源 1268:.tex/.latex → LaTeX-mode(AUCTeX 主模式名首字母大写);:mode 立即登记
  ;; auto-mode-alist,首次打开对应文件即触发 AUCTeX 加载(替代源里 after 内的 add-to-list)。
  :mode (("\\.tex\\'"   . LaTeX-mode)
         ("\\.latex\\'" . LaTeX-mode))
  :config
  ;; 源 1273:注册 zathura 前向搜索查看器(SyncTeX 正向定位)
  (add-to-list 'TeX-view-program-list '("zathura" zathura-forward-search))
  ;; 源 1333/1339:TeX-mode-map(LaTeX-mode-map 的父表)上 $→math-delimiters、\→宏插入
  (keymap-set TeX-mode-map "$"  #'math-delimiters-insert)
  (keymap-set TeX-mode-map "\\" #'TeX-insert-macro))

;; -------- LaTeX 专属(源 config.el:1268-1340,feature `latex`)--------
(with-eval-after-load 'latex
  ;; 源 1271:plain-TeX 文件也切到 LaTeX-mode
  (add-hook 'plain-TeX-mode-hook #'LaTeX-mode)
  ;; 源 1340:LaTeX-math-mode 二级前缀键设为 ~(默认是 `)
  (setopt LaTeX-math-abbrev-prefix "~")
  ;; 源 1334/1338:LaTeX-mode-map 上 $→math-delimiters、\→宏插入(与父表重复,忠实照抄)
  (keymap-set LaTeX-mode-map "$"  #'math-delimiters-insert)
  (keymap-set LaTeX-mode-map "\\" #'TeX-insert-macro))

;; ==================== math-delimiters(源 config.el:1333-1335 依赖)====================
;; 智能 $…$ / \(…\) 切换插入;:commands 生成 autoload,保证上面的 $ 绑定按下即可用。
(use-package math-delimiters
  :ensure (:host github :repo "oantolin/math-delimiters")
  :commands (math-delimiters-insert))

;; ==================== cdlatex(源 config.el:1276-1336)====================
;; Doom 的 `:lang (latex +cdlatex)` 自动挂 cdlatex;vanilla 需自己挂钩子。
;;   LaTeX-mode → cdlatex;org-mode → org-cdlatex(org 里也能用 cdlatex 数学快捷)。
(use-package cdlatex
  :hook ((LaTeX-mode . turn-on-cdlatex)
         (org-mode   . turn-on-org-cdlatex))
  :config
  ;; 源 1278-1281:安全「追加」TAB 缩写(不覆盖内置项)
  (setq cdlatex-command-alist
        (append '(("tr" "Insert triangle symbol" "\\triangle " cdlatex-position-cursor nil nil t)
                  ("ag" "Insert angle symbol"    "\\angle "    cdlatex-position-cursor nil nil t))
                cdlatex-command-alist))
  ;; 源 1284-1292:精准「修改」反引号二级菜单里的个别符号,不破坏 \alpha \beta 等原有项
  (setf (alist-get ?. cdlatex-math-symbol-alist) '("\\cdot" "\\ldots"))
  (setf (alist-get ?/ cdlatex-math-symbol-alist) '("\\not" "\\parallel"))
  (setf (alist-get ?| cdlatex-math-symbol-alist) '("\\mapsto" "\\longmapsto" "\\perp"))
  (setf (alist-get ?c cdlatex-math-symbol-alist) '("" "\\circ"))
  ;; 源 1336:让出 $ 键给 math-delimiters(cdlatex 默认会占 $ 自动配对)
  (keymap-set cdlatex-mode-map "$" nil))

;; -------- org-mode 里的 $(源 config.el:1335)--------
;; 与 LaTeX 一致:org 里 $ 也走 math-delimiters(需 org 加载后再绑)。
(with-eval-after-load 'org
  (keymap-set org-mode-map "$" #'math-delimiters-insert))

;; ==================== TeX-fold 自定义折叠(源 config.el:1343-1363)====================
;; 把光标所在的 {…} 组折叠显示为 "{...}"。函数体引用的 TeX-* 均由 AUCTeX 在调用时提供,
;; 顶层 defun 无妨(仅交互调用、且 tex-fold 已加载时才会触发)。
(defun mg-TeX-fold-brace ()
  "Hide the group in which point currently is located with \"{...}\"."
  (interactive)
  (let ((opening-brace (TeX-find-opening-brace))
        (closing-brace (TeX-find-closing-brace))
        priority ov)
    (if (and opening-brace closing-brace)
        (progn
          (setq priority (TeX-overlay-prioritize opening-brace closing-brace))
          (setq ov (make-overlay opening-brace closing-brace
                                 (current-buffer) t nil))
          (overlay-put ov 'category 'TeX-fold)
          (overlay-put ov 'priority priority)
          (overlay-put ov 'evaporate t)
          (overlay-put ov 'TeX-fold-display-string-spec "{...}")
          (TeX-fold-hide-item ov))
      (message "No group found"))))

;; 源 1362-1363:tex-fold 加载后,在其键表上把 p 绑到自定义折叠
(with-eval-after-load 'tex-fold
  (keymap-set TeX-fold-keymap "p" #'mg-TeX-fold-brace))

;; ==================== Asymptote(源 config.el:1370-1373 + packages.el:145)====================
;; asy-mode.el 随 TeXLive 分发,不用 elpaca 克隆:直接把 texlive 的 asymptote 目录加进
;; load-path(:ensure nil),按需 autoload。路径同 Doom packages.el 里的 :local-repo。
(use-package asy-mode
  :ensure nil
  :load-path "/home/coeus/usr/local/texlive/2024/texmf-dist/asymptote"
  :mode ("\\.asy\\'" . asy-mode)
  :commands (asy-insinuate-latex))

;; 源 1370-1372:asy-mode 加载后,若未定义 LaTeX-verbatim-regexp 则兜底赋值
(with-eval-after-load 'asy-mode
  (unless (boundp 'LaTeX-verbatim-regexp)
    (setq LaTeX-verbatim-regexp "verbatim\\*?")))

;; 源 1373:让 Asymptote 全局「插手」LaTeX(自动识别 asy 环境并联动)。
;; 放在 latex 加载后执行,与源在 `after! latex` 内的位置一致。
(with-eval-after-load 'latex
  (asy-insinuate-latex t))

(provide 'init-latex)
;;; init-latex.el ends here
