;;; config.el -*- lexical-binding: t; -*-

;; Personal Information
(setq user-full-name "User"
      user-mail-address "user@example.com")

;; Line Numbers
(setq display-line-numbers-type t)

;; =============================================================================
;; System Pywal Desktop Theme Integration
;; =============================================================================
(defun load-pywal-colors ()
  "Load Pywal desktop theme colors directly from ~/.cache/wal/colors into Emacs."
  (interactive)
  (let ((wal-colors-file (expand-file-name "~/.cache/wal/colors")))
    (when (file-exists-p wal-colors-file)
      (with-temp-buffer
        (insert-file-contents wal-colors-file)
        (let* ((lines (split-string (buffer-string) "\n" t))
               (bg (nth 0 lines))
               (c1 (nth 1 lines))
               (c2 (nth 2 lines))
               (c4 (nth 4 lines))
               (c6 (nth 6 lines))
               (fg (nth 7 lines))
               (alt-bg (nth 8 lines)))
          (when (and bg fg)
            (set-face-attribute 'default nil :background bg :foreground fg)
            (when (facep 'mode-line)
              (set-face-attribute 'mode-line nil :background alt-bg :foreground fg))
            (when (facep 'mode-line-inactive)
              (set-face-attribute 'mode-line-inactive nil :background bg :foreground alt-bg))
            (when (facep 'cursor)
              (set-face-attribute 'cursor nil :background c1))
            (when (facep 'region)
              (set-face-attribute 'region nil :background c4 :foreground bg))
            (when (facep 'hl-line)
              (set-face-attribute 'hl-line nil :background alt-bg))
            (when (facep 'font-lock-keyword-face)
              (set-face-attribute 'font-lock-keyword-face nil :foreground c1 :weight 'bold))
            (when (facep 'font-lock-string-face)
              (set-face-attribute 'font-lock-string-face nil :foreground c2))
            (when (facep 'font-lock-function-name-face)
              (set-face-attribute 'font-lock-function-name-face nil :foreground c6 :weight 'bold))))))))

(add-hook 'doom-load-theme-hook #'load-pywal-colors)
(load-pywal-colors)

;; =============================================================================
;; Org Mode & Agenda Configuration
;; =============================================================================
(setq org-directory "~/Brain/01-Agenda/")

(after! org
  ;; Recursively include all .org files under ~/Brain/01-Agenda/ for org-agenda
  (setq org-agenda-files (directory-files-recursively "~/Brain/01-Agenda/" "\\.org$"))

  ;; Custom TODO Keywords Workflow
  (setq org-todo-keywords
        '((sequence "TODO(t)" "NEXT(n)" "WAITING(w)" "|" "DONE(d)" "CANCELLED(c)")))

  ;; Org Capture Templates
  (setq org-capture-templates
        '(("d" "Daily Todo" entry
           (file+headline "~/Brain/01-Agenda/daily.org" "Tasks")
           "* TODO %?\n  SCHEDULED: %t\n  :PROPERTIES:\n  :CREATED: %U\n  :END:\n"
           :prepend t)
          ("w" "Weekly/Monthly Goal" entry
           (file+headline "~/Brain/01-Agenda/weekly.org" "Goals")
           "* TODO %?\n  :PROPERTIES:\n  :CREATED: %U\n  :END:\n"
           :prepend t)
          ("p" "Project Task" entry
           (file+headline "~/Brain/01-Agenda/long_term.org" "Projects")
           "* TODO %?\n  :PROPERTIES:\n  :CREATED: %U\n  :END:\n"
           :prepend t))))

;; =============================================================================
;; Org-Roam Interactive Web Graph View (org-roam-ui)
;; =============================================================================
(use-package! org-roam-ui
  :after org-roam
  :config
  (setq org-roam-ui-sync-theme t
        org-roam-ui-follow t
        org-roam-ui-update-on-save t
        org-roam-ui-open-on-start nil))

;; =============================================================================
;; Org Super Agenda Extension
;; =============================================================================
(use-package! org-super-agenda
  :after org-agenda
  :config
  (org-super-agenda-mode 1))

;; =============================================================================
;; Org-Export & PDF / LaTeX Settings
;; =============================================================================
(after! ox-latex
  (setq org-latex-compiler "xelatex")
  (setq org-latex-pdf-process
        '("xelatex -interaction nonstopmode -output-directory %o %f"
          "xelatex -interaction nonstopmode -output-directory %o %f"
          "xelatex -interaction nonstopmode -output-directory %o %f")))

;; =============================================================================
;; Obsidian Integration (obsidian.el)
;; =============================================================================
(use-package! obsidian
  :ensure t
  :config
  (setq obsidian-directory (expand-file-name "~/Brain/"))
  (obsidian-enable-minor-mode)
  (global-obsidian-mode t))
