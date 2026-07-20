;;; init-octave.el --- Octave / MATLAB-兼容 数值计算(内置 octave-mode + REPL) -*- lexical-binding: t; -*-

;; 设计:全部用 Emacs 内置能力,零外部包 / 零 LSP——
;;   · octave-mode          .m 源码的主模式(语法高亮、缩进、块补全、`octave-help`)
;;   · inferior-octave-mode 交互式 REPL(comint),源码里一键把行/块/函数/整 buffer 送过去跑
;;   · 补全 = octave-completion-at-point(REPL 在跑时向 Octave 问符号)接到 company-capf
;;   · 文档 = octave-eldoc-function(回显参数)+ octave-help(查函数手册)
;; 前置:VM 上须装 octave 二进制 —— `sudo pacman -S octave`(REPL/补全/help 都靠它)。

;; ==================== 文件关联(.m → octave-mode)====================
;; 两个抢 .m 的对手:
;;   1. Emacs 默认 `octave-maybe-mode'(弹问 Octave/Objective-C);
;;   2. xah-wolfram-mode 的 autoload 也把 .m 占了(Mathematica package 文件惯用 .m)。
;; auto-mode-alist 从前往后、首个匹配即胜;add-to-list 是前插。xah-wolfram 随 elpaca
;; 队列在 init 之后才激活并前插其 .m,会盖过这里在启动时插的项 → 它赢。故不能只 add-to-list,
;; 需在【所有包激活后】把 octave 断言到队首。
(defun my/octave-claim-dot-m ()
  "确保 .m → `octave-mode' 排在 `auto-mode-alist' 最前,压过 xah-wolfram-mode 的抢占."
  (setq auto-mode-alist (assoc-delete-all "\\.m\\'" auto-mode-alist)) ; 删同串旧项(含本函数上次插的 / xah 若用同串)
  (push '("\\.m\\'" . octave-mode) auto-mode-alist))                  ; 无条件前插到队首
(my/octave-claim-dot-m)                                        ; 立即断言
(with-eval-after-load 'xah-wolfram-mode (my/octave-claim-dot-m)) ; xah 加载后再断言(兜同会话内后加载)
(add-hook 'elpaca-after-init-hook #'my/octave-claim-dot-m)     ; 关键:所有包激活完毕后最终断言

;; ==================== REPL(inferior-octave)====================
(setq inferior-octave-program "octave"          ; 可执行文件名(在 PATH 里)
      ;; --no-gui:CLI 下别去拉 GUI;REPL 交互体验交给 comint,不用 octave 自带行编辑。
      inferior-octave-startup-args '("--no-gui"))

;; ==================== octave-mode ====================
(use-package octave
  :ensure nil                                    ; 内置,不走包管理
  :config
  (setq octave-block-offset 2                    ; if/for/function 块体缩进 2 格
        octave-blink-matching-block t)           ; 输入 end 时闪一下对应的 if/for(默认开)

  ;; -------- 源码 → REPL 发送 / REPL 控制(源码 buffer 里的常用键)--------
  ;; 说明:原生把发送命令都塞在 `C-c C-i …' 双前缀下(手感差),这里提到单前缀。
  ;;   octave-send-line 自带"发送后跳到下一有效代码行"(octave-send-line-auto-forward=t),
  ;;   所以 C-c C-l / C-<return> 就是"逐行执行往下走"。发送会自动启动 REPL(无需先手动开)。
  (keymap-set octave-mode-map "C-c C-z"    #'run-octave)              ; 启动 / 切到 REPL
  (keymap-set octave-mode-map "C-c C-l"    #'octave-send-line)        ; 发送当前行并跳下一行
  (keymap-set octave-mode-map "C-<return>" #'octave-send-line)        ; 同上(顺手键)
  (keymap-set octave-mode-map "C-c C-r"    #'octave-send-region)      ; 发送选区
  (keymap-set octave-mode-map "C-c C-b"    #'octave-send-block)       ; 发送光标所在块(if/for/function…)
  (keymap-set octave-mode-map "C-c C-c"    #'octave-send-defun)       ; 发送当前函数
  (keymap-set octave-mode-map "C-c C-u"    #'octave-send-buffer)      ; 发送整个 buffer(u = whole)
  (keymap-set octave-mode-map "C-c C-s"    #'octave-show-process-buffer) ; 显示 REPL 窗口
  ;; -------- 查文档 / 定义 --------
  (keymap-set octave-mode-map "C-c C-d"    #'octave-help)             ; 查光标处函数的 Octave 手册
  (keymap-set octave-mode-map "C-c C-a"    #'octave-lookfor))         ; lookfor:按关键词搜函数(apropos)

;; -------- 源码 buffer:补全后端 + eldoc --------
(defun my/octave-mode-setup ()
  "Octave 源码 buffer 的补全/文档增强."
  (eldoc-mode 1)                                 ; 用内置 octave-eldoc-function 回显函数签名
  ;; company-capf 吃 octave-completion-at-point(REPL 在跑时补全 Octave 符号 + 当前文件单词)
  (setq-local company-backends
              '((company-capf company-dabbrev-code company-dabbrev :separate))))
(add-hook 'octave-mode-hook #'my/octave-mode-setup)

;; -------- REPL buffer:同样开补全 + eldoc --------
(add-hook 'inferior-octave-mode-hook
          (lambda ()
            (eldoc-mode 1)
            (setq-local company-backends
                        '((company-capf company-dabbrev-code)))))

(provide 'init-octave)
;;; init-octave.el ends here
