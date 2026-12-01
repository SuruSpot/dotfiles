;;; init.el -*- lexical-binding: t; -*-

;; This file controls what Doom modules are enabled and what order they load
;; in. Remember to run 'doom sync' after modifying it!

(doom! :completion
       company           ; the ultimate code completion backend
       vertico           ; the search engine of the future

       :ui
       doom              ; what makes DOOM look the way it does
       dashboard         ; a nifty splash screen for Emacs
       hl-todo           ; highlight TODO/FIXME/NOTE/DEPRECATED/HACK/REVIEW
       modeline          ; snazzy, Atom-inspired modeline, modern looks
       ophints           ; highlight the region an operation acts on
       (popup +defaults)   ; tame sudden & unexpected popups
       treemacs          ; a project drawer, like neotree but better
       (vc-gutter +pretty) ; vcs diff in the fringe
       vi-tilde-fringe   ; fringe tildes to mark beyond EOB
       workspaces        ; tab emulation, persistent & isolate workspaces
       zen               ; distraction-free coding or writing

       :editor
       (evil +everywhere); come to the dark side, we have cookies
       file-templates    ; auto-snippets for empty files
       fold              ; (un)fold code
       (format +onsave)  ; automated formatting
       snippets          ; my snippet collection
       word-wrap         ; soft wrapping with language awareness

       :emacs
       dired             ; making file management fun again
       electric          ; smarter, automated indentation
       undo              ; persistent, smarter undo for your code
       vc                ; version-control and Git support

       :term
       vterm             ; the best terminal emulator in Emacs

       :checkers
       syntax            ; taming syntax errors on the fly

       :tools
       (eval +overlay)     ; run code, evaluate expressions
       lookup              ; navigate your code and its documentation
       lsp               ; M-x vscode
       magit             ; a git porcelain for Emacs

       :lang
       emacs-lisp        ; drown in parentheses
       (markdown +obsidian) ; markdown formatting & obsidian support
       (org +pretty +roam2 +pandoc +drag-ndrop) ; organize your life in plain text
       sh                ; she-ells

       :config
       (default +bindings +smartparens))
