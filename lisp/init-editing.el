;;; init-editing.el --- keybindings, snippets, pairs, spell, edit defuns -*- lexical-binding: t; -*-

;; ==================== 括号配对(替代 smartparens)====================
(electric-pair-mode 1)
(show-paren-mode 1)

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
(keymap-global-set "C-c b" #'bing-dict-brief)           ; T12
(keymap-global-set "C-c d" #'sdcv-search-pointer)       ; T12
(keymap-global-set "C-c D" #'sdcv-search-pointer+)      ; T12
;; 源用 C-c C-p,但 org-mode-map 把 C-c C-p 占给了 org-previous-visible-heading(局部表优先);
;; 改用 C-c p(org 不占,全局通吃),删除光标处的一对配对括号。
(keymap-global-set "C-c p" #'delete-pair)
(keymap-global-set "C-c y" #'google-translate-at-point) ; T12
(keymap-global-set "C-x f" #'find-file-at-point)
(keymap-global-set "C-x 8 n" #'nerd-icons-insert)       ; T5(nerd-icons)
(keymap-global-set "C-c q r" #'restart-emacs)		; Restart Emacs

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

;; ==================== yasnippet ====================
(use-package yasnippet
  :init (yas-global-mode 1)
  :custom (yas-snippet-dirs (list (expand-file-name "snippets" user-emacs-directory))))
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

;; ==================== flyspell + ispell(源 config.el:127-131)====================
;; Doom spell +aspell → vanilla 显式指定 aspell + 个人词典(路径改 user-emacs-directory)
(setq ispell-program-name "aspell")
(with-eval-after-load 'ispell
  (setq ispell-personal-dictionary (expand-file-name ".ispell_personal" user-emacs-directory)
        ispell-alternate-dictionary (expand-file-name "english-words.txt" user-emacs-directory)))
(add-hook 'text-mode-hook #'flyspell-mode)
(add-hook 'prog-mode-hook #'flyspell-prog-mode)

(provide 'init-editing)
;;; init-editing.el ends here
