;;; custom.el --- Customize-generated settings  -*- lexical-binding: t; -*-
(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 ;; ---- 从 Doom custom.el 迁入,仅保留 vanilla 里确有对应功能的项 ----
 ;; 丢弃项:custom-safe-themes(那是 Doom 主题哈希;vanilla 用内置 whiteboard,无需标记)、
 ;;         elfeed-feeds / magit-todos-insert-after(elfeed、magit-todos 未迁移)。
 '(auth-source-save-behavior nil)
 '(consult-ripgrep-args
   "rg --null --line-buffered --color=never --max-columns=5000 --path-separator /   --smart-case --no-heading --with-filename --line-number --search-zip")
 '(newsticker-url-list
   '(("SaCha Chua" "https://sachachua.com/blog/category/emacs-news/feed/index.xml"
      nil nil nil)
     ("Zhihu" "http://www.zhihu.com/rss" nil nil nil)
     ("Zhihu Daily" "https://feeds.feedburner.com/zhihu-daily" nil nil nil)
     ("emacslife" "https://planet.emacslife.com/atom.xml" nil nil nil)))
 '(org-safe-remote-resources
   '("\\`https://fniessen\\.github\\.io/org-html-themes/org/html-theme-readtheorg\\.setup\\'"
     "\\`https://fniessen\\.github\\.io/org-html-themes/org/html-theme-bigblow\\.setup\\'"
     "\\`https://fniessen\\.github\\.io/org-html-themes/org/theme-bigblow\\.setup\\'"
     "\\`https://fniessen\\.github\\.io/org-html-themes/org/theme-readtheorg\\.setup\\'"))
 '(safe-local-variable-values '((TeX-master . t) (TeX-engine . xetex))))
(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )
