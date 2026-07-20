;;; init-editing.el --- keybindings, snippets, pairs, spell, edit defuns -*- lexical-binding: t; -*-

;; ==================== 括号配对(替代 smartparens)====================
(electric-pair-mode 1)
(show-paren-mode 1)

;; ==================== 缩进:elisp 保存时整理缩进(用空格,不用 Tab)====================
(defun my/elisp-reindent-on-save ()
  "Reindent an Emacs Lisp buffer with spaces before saving."
  (when (derived-mode-p 'emacs-lisp-mode 'lisp-data-mode)
    (setq-local indent-tabs-mode nil)
    (indent-region (point-min) (point-max))))
(add-hook 'before-save-hook #'my/elisp-reindent-on-save)

;; ==================== 全局快捷键(源 config.el:133-154)====================
;; 注:部分命令(bing-dict/sdcv/google-translate/nerd-icons-insert)由后续模块(T5/T12)
;;     提供,绑定符号先在此登记,对应包加载后即生效。
(keymap-global-set "C-<right>" #'forward-sexp)
(keymap-global-set "C-<left>"  #'backward-sexp)
(keymap-global-set "M-<right>" #'right-word)
(keymap-global-set "M-<left>"  #'left-word)
(keymap-global-set "C-x <up>"   #'other-window)
(keymap-global-set "C-x <down>" #'other-window)
(keymap-global-set "C-c 0" #'search-forward)
(keymap-global-set "C-c +" #'pop-global-mark)
(keymap-global-set "C-c \"" #'align-entire)
(keymap-global-set "S-<f1>" #'calendar)
(keymap-global-set "<f4>" #'kill-current-buffer)
(keymap-global-set "C-c q r" #'restart-emacs)           ; 重启 Emacs(Emacs 29+ 内置命令,无需装包)
(keymap-global-set "C-c b" #'bing-dict-brief)           ; T12
(keymap-global-set "C-c d" #'sdcv-search-pointer)       ; T12
(keymap-global-set "C-c D" #'sdcv-search-pointer+)      ; T12
;; 源用 C-c C-p,但 org-mode-map 把 C-c C-p 占给了 org-previous-visible-heading(局部表优先);
;; 改用 C-c p(org 不占,全局通吃),删除光标处的一对配对括号。
(keymap-global-set "C-c p" #'delete-pair)
(keymap-global-set "C-c y" #'google-translate-at-point) ; T12
(keymap-global-set "C-x f" #'find-file-at-point)
(keymap-global-set "C-x 8 n" #'nerd-icons-insert)       ; T5(nerd-icons)

;; ==================== 编辑 defun(源 config.el:1585-1603, 1413-1418)====================
(defun center-column ()
  "使当前列在窗口中居中."
  (interactive)
  (let* ((win (selected-window))
         (win-width (window-width win))
         (cur-col (current-column))
         (target-pos (max 0 (- cur-col (/ win-width 2)))))
    (set-window-hscroll win target-pos)))
(keymap-global-set "C-M-l" #'center-column)   ; 源用 (kbd "M-C-l"),规范序为 C-M-l

(defun center-point ()
  "使光标点居中显示."
  (interactive)
  (recenter)
  (center-column))
(keymap-global-set "C-c -" #'center-point)

(defun my-reverse-region (beg end)
  "Reverse characters between BEG and END."
  (interactive "r")
  (let ((region (buffer-substring beg end)))
    (delete-region beg end)
    (insert (nreverse region))))

;; ==================== undo:持久化撤销(替代 Doom :undo 模块,默认无 +tree)====================
;; Doom :undo 三件套:undo-fu(更线性的撤销/重做)+ undo-fu-session(把 undo 历史落盘,
;; 重开文件仍可撤销,★你要的功能★)+ vundo(可视化撤销树)。不含 undo-tree——Doom 只在
;; +tree flag 下才用它,你 init.el 的 `undo` 无 flag,故对齐 Doom 默认。
;;
;; 原理:Emacs 的 undo 历史只在内存 buffer-undo-list 里,退出即丢,内置无持久化。
;; undo-fu-session 在 kill-buffer/kill-emacs 时按文件路径把 undo-list 序列化压缩存盘,
;; 下次访问同一文件再反序列化灌回——这才是"关掉重开还留 undo"的来源。

;; 加大 undo 上限(默认偏小,长编辑会截断历史,落盘后重开也没多少可撤);数值取 Doom :undo 同款。
(setq undo-limit        400000      ; 0.4 MB
      undo-strong-limit 3000000     ; 3 MB
      undo-outer-limit  48000000)   ; 48 MB

(use-package undo-fu
  :config
  (setq undo-fu-allow-undo-in-region t)   ; 允许选区内撤销(默认关),更贴近直觉
  ;; 非 evil:接管三个标准 undo 键 + C-?(C-S-/)做 redo;不碰 C-z(仍为挂起帧)。
  (keymap-global-set "C-/"   #'undo-fu-only-undo)
  (keymap-global-set "C-_"   #'undo-fu-only-undo)
  (keymap-global-set "C-x u" #'undo-fu-only-undo)
  (keymap-global-set "C-?"   #'undo-fu-only-redo))

(use-package undo-fu-session
  :init
  ;; 存档目录交给 no-littering 收进 var/(显式写出自证路径;no-littering 其实也已默认设它)。
  (setq undo-fu-session-directory
        (no-littering-expand-var-file-name "undo-fu-session/"))
  (undo-fu-session-global-mode 1))

(use-package vundo
  :commands (vundo)
  :init (keymap-global-set "C-x U" #'vundo)   ; 大写 U,紧挨 C-x u;buffer 内 f/b/n/p 或方向键导航,q 退出
  :config
  (setq vundo-glyph-alist vundo-unicode-symbols))  ; Unicode 画更漂亮的树

;; ==================== yasnippet ====================
(use-package yasnippet
  ;; 延迟:首次进入 prog/text/conf 模式才加载并扫描片段(替代启动即跑的 yas-global-mode)。
  :hook ((prog-mode text-mode conf-mode) . yas-minor-mode)
  :custom (yas-snippet-dirs (list (expand-file-name "snippets" user-emacs-directory)))
  :config (yas-reload-all))
(use-package yasnippet-snippets :after yasnippet)  ; 社区常用片段集(可按需删)

;; ==================== stripspace(源 config.el:1637-1642):保存前删行尾空白 ====================
(use-package stripspace
  :hook ((prog-mode . stripspace-local-mode)
         (text-mode . stripspace-local-mode)
         (conf-mode . stripspace-local-mode)
         (org-mode  . stripspace-local-mode)))

;; ==================== hideshow 代码折叠(源 config.el:1852-1870)====================
(use-package hideshow
  :ensure nil                                   ; 内置
  :hook (prog-mode . hs-minor-mode)
  :init
  ;; 前缀改为 M-o(须在加载前设,否则键表生成不对)
  (setq hs-minor-mode-prefix (kbd "M-o"))
  :config
  (keymap-set hs-minor-mode-map "M-o h" #'hs-hide-block)     ; 隐藏当前块
  (keymap-set hs-minor-mode-map "M-o s" #'hs-show-block)     ; 展开当前块
  (keymap-set hs-minor-mode-map "M-o t" #'hs-toggle-hiding)  ; 切换
  (keymap-set hs-minor-mode-map "M-o a" #'hs-hide-all)       ; 全部隐藏
  (keymap-set hs-minor-mode-map "M-o A" #'hs-show-all))      ; 全部展开

;; ==================== 折行:单词不从中间断(word-wrap)====================
;; 三个概念别混:
;;   · truncate-lines 非 nil → 长行【不折】,超出右边被截断(行尾一个 $,M-x toggle-truncate-lines 切)。
;;   · truncate-lines 为 nil → 长行【折】显示(默认)。但默认在【窗口右边缘】硬断,
;;     不认单词边界,于是 "charges" 被劈成 "c/harged"(截图现象)。
;;   · word-wrap 非 nil    → 折行时只在【空白处】断,单词保持完整。仅在"折行"时才生效
;;     (即 truncate-lines 为 nil 时);对中文按字断,无影响。
;; 全局设默认:任何会折行的缓冲区(含 *scratch*)都按单词折。
(setq-default word-wrap t)
;; 散文缓冲区(text/org/markdown 派生自 text-mode)再开 visual-line-mode:
;; 除 word-wrap 外,还让 C-a/C-e/C-k、上下移动按【可视行】而非逻辑行操作,读长段落更顺手。
(add-hook 'text-mode-hook #'visual-line-mode)

;; ==================== C-x C-f 建新文件时,顺带创建缺失的父目录 ====================
;; C-x C-f ~/a/b/c/file 若 a/b/c 尚不存在,原生不会建目录,存盘时报 "No such directory"。
;; 挂 `find-file-not-found-functions'(仅在【文件不存在】时触发,即新建场景):当场问是否
;; 创建其父目录。比挂 before-save-hook 更早、更干净——打开时就建好,不影响存已有文件。
(defun my/create-non-existent-directory ()
  "访问的文件其父目录不存在时,询问是否创建(用于 C-x C-f 建新文件夹+文件)."
  (let ((parent (file-name-directory buffer-file-name)))
    (when (and parent
               (not (file-exists-p parent))
               (y-or-n-p (format "目录 `%s' 不存在,创建它? " parent)))
      (make-directory parent t))))          ; t = 递归建多级目录
(add-to-list 'find-file-not-found-functions #'my/create-non-existent-directory)

;; ==================== flyspell + ispell(源 config.el:127-131)====================
;; Doom spell +aspell → vanilla 显式指定 aspell + 个人词典(路径改 user-emacs-directory)
(setq ispell-program-name "aspell")
(with-eval-after-load 'ispell
  (setq ispell-dictionary "en"                     ; 默认英文词典(须系统装 aspell-en)
        ;; ★ 把 aspell 真正配成纠错后端 ★:以下两参数原由 Doom 的 +aspell flag 自动设,
        ;; vanilla 随 flag 一起丢了——缺它们时 flyspell-correct 建议很差甚至起不来。
        ;;   --sug-mode=ultra:最快的建议算法(交互纠错够用,慢 VM 友好);
        ;;   --camel-case    :识别 camelCase 标识符,代码里不再逐段误报(aspell ≥0.60.8,
        ;;                     取代旧的 --run-together,后者误报多)。
        ispell-extra-args '("--sug-mode=ultra" "--camel-case")
        ispell-personal-dictionary (expand-file-name ".ispell_personal" user-emacs-directory)
        ispell-alternate-dictionary (expand-file-name "english-words.txt" user-emacs-directory)))
(add-hook 'text-mode-hook #'flyspell-mode)
(add-hook 'prog-mode-hook #'flyspell-prog-mode)

;; ==================== flyspell-correct + flyspell-lazy(Doom spell +flyspell)====================
;; 你用 vertico:flyspell-correct 自动走 completing-read(= 你的 vertico/consult UI),
;; 故【不装】-ivy/-helm/-popup 后端(Doom 规则:ivy/helm/vertico 存在时就不装 popup)。
;; 键位:C-; 已被 embark-act 占用,改 remap 内置 ispell-word(默认 M-$)——保留肌肉记忆,
;; 命令升级为带 UI 的就近纠错(Doom spell 模块同款 remap)。
(use-package flyspell-correct
  :after flyspell
  :commands (flyspell-correct-at-point))

;; M-$ 纠错:检查光标处的词,并【只纠这个词】,用 vertico 候选。
;; 设计要点(针对之前三个坑逐一治):
;;   1. 全局绑定(不挂 flyspell-mode-map)——*scratch*/代码等没开 flyspell-mode 的缓冲区也生效,
;;      不会落回原生 ispell-word 的老界面;
;;   2. 用 flyspell-correct-at-point(只纠光标处)而非 wrapper(会向前搜到上一个错词);
;;   3. 命令内先 (flyspell-word) 强制现在就查该词、并 let 掉"只查注释/字符串"的过滤,
;;      故按键即纠,不依赖 flyspell-lazy 是否已空闲扫描,也不受 prog 模式过滤限制。
(defun my/flyspell-correct-dwim ()
  "检查并纠正光标处的单词,用 completing-read(vertico)列候选;只针对光标所在的词。"
  (interactive)
  (require 'flyspell)
  (require 'flyspell-correct)
  (let ((flyspell-generic-check-word-predicate nil))  ; 强制查光标处词,忽略 prog 的注释/字符串过滤
    (flyspell-word))                                   ; 拼错则在该词上打 overlay
  (flyspell-correct-at-point))                          ; 只纠光标处 overlay → vertico 候选
(keymap-global-set "<remap> <ispell-word>" #'my/flyspell-correct-dwim)  ; 即 M-$

;; flyspell-lazy:改为"空闲时批量拼检",不再每敲一键就跑 aspell 子进程——慢 VM 上尤其值。
(use-package flyspell-lazy
  :after flyspell
  :config (flyspell-lazy-mode 1))

(provide 'init-editing)
;;; init-editing.el ends here
