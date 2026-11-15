(define-module (wonko homes)
  #:use-module (guix gexp)
  #:use-module (guix modules)
  #:use-module (guix packages)
  #:use-module (guix build utils)
  #:use-module (guix channels)
  #:use-module (guix profiles)
  #:use-module (gnu)
  #:use-module (gnu home)
  #:use-module (gnu system shadow)
  #:use-module (gnu services)
  #:use-module (srfi srfi-1)
  #:use-module (srfi srfi-11)
  #:use-module (ice-9 match)
  #:use-module (ice-9 regex)
  ;; services
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu home services desktop)
  #:use-module (gnu home services shells)
  #:use-module (gnu home services sound)
  #:use-module (gnu home services gnupg)
  #:use-module (gnu home services xdg)
  #:use-module (gnu home services dict)
  #:use-module (gnu services dict)
  #:use-module (gnu services shepherd)
  #:use-module (wonko packages emacs-xyz)
  #:use-module (wonko packages matrix)
  #:use-module (wonko packages bash)
  #:use-module (wonko packages toys) ;; REVIEW: oneko
  ;; my stuff
  #:use-module (wonko defs)
  #:use-module (wonko fleet)
  #:use-module (wonko dotfiles)
  #:use-module (wonko pkgs))

(use-package-modules
 fonts fontutils unicode
 emacs emacs-xyz
 gnupg
 aspell hunspell libreoffice
 glib pulseaudio xorg toys linux xdisorg suckless music image-viewers
 xfce lxde gnome kde-plasma kde-frameworks
 admin databases version-control tmux ssh rust-apps gnupg password-utils bash
 networking
 bittorrent tor
 haskell-apps compression commencement pkg-config base gdb m4 maths man
 ;; services
 freedesktop matrix window-management compton
 kde-internet synergy)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; home components

(define %term-cmd "kitty")

(define* (make-emacs-values-service #:key
                                    (font-size                          120)
                                    (modeline-height                    40)
                                    (theme                              "doom-laserwave")
                                    (org-agenda-tags-column             80)
                                    (org-habit-preceding-days           48)
                                    (window-divider-default-right-width 2))
  (simple-service
   'emacsd-generated-config-files
   home-files-service-type
   (list
    `(".emacs.d/generated-values.el"
      ,(mixed-text-file
        "emacs_values_el"
        ";;; generated-values.el -*- lexical-binding: t; -*-\n"
        (object->string
         `(progn
           (setq
            my/theme                                ,theme
            my/font-size                            ,font-size
            my/modeline-height                      ,modeline-height
            my/org-agenda-tags-column               ,org-agenda-tags-column
            my/org-habit-preceding-days             ,org-habit-preceding-days
            my/window-divider-default-right-width   ,window-divider-default-right-width
            my/wake-up-notification-file            ,%wake-up-notification-file
            my/background-colour                    ,%background-colour
            my/foreground-hl-colour                 ,%foreground-hl-colour
            my/font           ,%font
            my/lambda-project ,%lambda-project
            my/term-cmd       ,%term-cmd
            my/lock-cmd       ,(apply string-append
                                      (concatenate
                                       ((@ (srfi srfi-1) zip)
                                        %lock-cmd (circular-list " ")))))
           (provide 'conf/generated-values))))))))

(define-public %profiles
  ;; ((name, packages, pinned channel))
  `(("borked-chrome" ,%borked-2026-02
     (list (channel
             (name 'guix)
             (url "https://codeberg.org/guix/guix")
             (branch "master")
             (commit
              "ec5fb6678f8268437b1940f7ed2f2b72d62ab4e0")
             (introduction
              (make-channel-introduction
               "9edb3f66fd807b096b48283debdcddccfea34bad"
               (openpgp-fingerprint
                "BBB0 2DDF 2CEA F6A8 0D1D  E643 A2A0 6DF2 A33A 54FA"))))))))

(define-public (profiles->names ps)
  (map car ps))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; bash

(define %aliases
  `(("sudo"  . "sudo ") ;; makes aliases available when sudoing
    ("cd"    . "pushd")
    ("p"     . "popd")
    ("g"     . "git")
    ("psrg"  . "ps aux | rg -M0")
    ("df"    . "df -h")
    ("dmesg" . "dmesg -PHe")
    ("free"  . "free -h")
    ("grep"  . "grep --color=auto")
    ("ls"    . "ls --color=auto")
    ("ll"    . "ls -l --color=auto")
    ("la"    . "ls -A --color=auto")
    ("lla"   . "ls -lA --color=auto")
    ("lsd"   . "ls -lAc --color=auto")
    ("t"     . "tree -C")
    ("tarc"  . "tar -cavf")
    ("tarx"  . "tar -xavf")
    ("tart"  . "tar -tavf")
    ("rsy"   . "rsync -hrlpD --append-verify --progress")
    ("copy"  . "rsy")
    ("nmcli" . "nmcli -c yes")
    ("ip"    . "ip -c -h")
    ("v"     . "vim")
    ("kys"   . "exit")))

(define guile-load-path
  (string-append %lambda-project
                 ":/code/guix"
                 ":/code/nonguix"
                 ":/code/maxipassat/maxipassat"
                 ":$HOME/.config/guix/current/share/guile/site/3.0/"
                 ":$GUILE_LOAD_PATH"))

(define guile-load-compiled-path
  (string-append "$HOME/.config/guix/current/lib/guile/3.0/site-ccache/"
                 ":$GUILE_LOAD_COMPILED_PATH"))

(define-public %wonko-env
  `(("HISTFILESIZE"                    . "1000")
    ("HISTSIZE"                        . "1000")
    ("HISTFILE"                        . "$XDG_CACHE_HOME/.bash_history")
    ("HISTCONTROL"                     . "ignorespace")
    ("PAGER"                           . "")
    ("DICTIONARY"                      . "en_GB-ise") ;; hunspell
    ("DISPLAY"                         . ":9")
    ("BLOCK_SIZE"                      . "human-readable")
    ("PATH"                            . "$HOME/local/bin:$PATH")
    ("GUIX_EXTRA_PROFILES"             . ,%guix-extra-profiles-dir)
    ("GUILE_LOAD_PATH"                 . ,guile-load-path)
    ("GUILE_LOAD_COMPILED_PATH"        . ,guile-load-compiled-path)
    ("GUIX_LOCPATH"                    . "$HOME/.guix-home/profile/lib/locale")
    ("LANG"                            . "en_GB.utf8")
    ("PASSWORD_STORE_DIR"              . "/data/pass")
    ("PASSWORD_STORE_GENERATED_LENGTH" . "33")
    ;; ("PS1"                          . "in bashrc because I want it after /etc/bashrc")
    ("RIPGREP_CONFIG_PATH"             . "$HOME/.config/ripgrep/ripgreprc")
    ;; GREP: this concerns multi/compose key/accents/exwm-xim/input methods
    ("XMODIFIER"                       . "@im=exwm-xim")
    ("GTK_IM_MODULE"                   . "xim")
    ("QT_IM_MODULE"                    . "xim")
    ("CLUTTER_IM_MODULE"               . "xim")
    ;; xorg appearance:
    ("GTK_THEME"                       . "Breeze-Dark")
    ;; QT: in conjunction with .config/kdeglobals further down:
    ("QT_PLUGIN_PATH"                  . "$HOME/.guix-home/profile/lib/qt6/plugins")
    ("QT_STYLE_OVERRIDE"               . "Breeze")
    ("XCURSOR_THEME"                   . "breeze_cursors")
    ("XCURSOR_SIZE"                    . "32")))

(define-public %wonko-bash-config
  (home-bash-configuration
    (guix-defaults? #f)
    (aliases %aliases)
    (environment-variables %wonko-env)
    (bashrc
     (list
      (mixed-text-file
       "bash-options"
       "# Source the system-wide file.\n"
       "[ -f /etc/bashrc ] && source /etc/bashrc\n")
      (mixed-text-file
       "path-setup"
       "# Source my paths:\n"
       "source ~/.profile\n")
      (mixed-text-file
       "interactive-shell-bash-options"
       "[[ $- != *i* ]] && return ## ssh/non-interactive shells exit here\n"
       "shopt -s autocd\n"
       "shopt -s extglob\n"
       "shopt -s globstar\n"
       "shopt -s nocaseglob\n"
       ;; this affects emacs' completion:
       "bind 'set completion-ignore-case on' 2> /dev/null\n"
       "[ x$TERM = xtramp ] && return\n"
       "[ x$TERM = xeterm-color ] && bind 'set enable-bracketed-paste off' 2> /dev/null\n"
       "PS1='\\[\\e[0;35m\\]╭─ $(if [ x$? = x0 ]; then echo 🍏; else echo 🍎 [$?]; fi)"
       " \\A 🦄 \\u@\\h "
       "$(if [ -z \"$SSH_CLIENT\" ]; then echo 🌈; else echo 📡; fi)"
       " \\w${GUIX_ENVIRONMENT:+ [env]}\n╰─ 🪄\\[\\e[m\\] '\n"
       "set -o vi\n"
       "bind '\"jj\":vi-movement-mode'\n")))))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; shepherd

(define x11-respawn-config-shepherd-service
  (shepherd-service
    (provision '(respawn-config))
    (respawn? #t)
    (respawn-delay 5) ;; retry every 5s
    (respawn-limit
     (let ((grace (* 5 60))) ;; 5 minute grace period
       `(quote
         ( ,grace .                           ;; admins hate this one simple trick:
           ,(- (/ grace respawn-delay) 1))))) ;; change -1 to +1 for infinite respawn
    (documentation "respawn settings that allow respawning x services after xorg server restart")))

(define-public %common-shepherd-service
  (simple-service
   'common-shepherd home-shepherd-service-type
   (list
    (shepherd-service
      (provision '(kill-dunst))
      (one-shot? #t)
      (start #~(lambda _
                 (system
                  (string-append
                   #$psmisc "/bin/killall " #$dunst "/bin/dunst"))))
      (documentation "kill dbus started dunst from previous X session")))))

(define-public %vanilla-shepherd-wonko-service
  (service
   home-shepherd-service-type
   (home-shepherd-configuration
     (services
      (list
       (shepherd-service
         (inherit x11-respawn-config-shepherd-service)
         (provision '(picom))
         (start #~(make-forkexec-constructor
                   (list #$(file-append picom "/bin/picom")
                         "--backend=glx"
                         "--corner-radius=20" ;; --rounded-corners-exclude
                         "--inactive-opacity=0.5"
                         "--opacity-rule=10:name *= 'oneko'")
                   #:log-file #$(home-log-path "picom")))
         (stop #~(make-kill-destructor))
         (documentation "bling"))
       (shepherd-service
         (provision '(pantalaimon))
         (start #~(make-forkexec-constructor
                   ;; (list "/run/current-system/comms-profile/bin/pantalaimon")
                   (list #$(file-append pantalaimon "/bin/pantalaimon"))
                   #:environment-variables (cons ;; https://lists.gnu.org/archive/html/help-guix/2025-05/msg00006.html
                                            "GI_TYPELIB_PATH=/run/current-system/comms-profile/lib/girepository-1.0:/run/current-system/comms-profile/lib/girepository-1.0:/run/current-system/comms-profile/lib/girepository-1.0:/run/current-system/comms-profile/lib/girepository-1.0:/run/current-system/comms-profile/lib/girepository-1.0"
                                            (default-environment-variables))
                   #:log-file #$(home-log-path "matrix")))
         (stop #~(make-kill-destructor))
         (documentation "Crypto back-end server for ement.el"))
       (shepherd-service
         (provision '(guix-repl))
         (start #~(make-forkexec-constructor
                   (list
                    (string-append (getenv "HOME") "/.config/guix/current/bin/guix")
                    "repl" "--listen=tcp:37146")
                   #:environment-variables
                   (cons* "INSIDE_EMACS=1"
                          (string-append "GUILE_LOAD_PATH=" #$guile-load-path)
                          (string-append "GUILE_LOAD_COMPILED_PATH=" #$guile-load-compiled-path)
                          (default-environment-variables))
                   #:log-file #$(home-log-path "guix-repl")))
         (stop #~(make-kill-destructor))
         (documentation "REPL to me, like lovers do"))
       (shepherd-service
         (inherit x11-respawn-config-shepherd-service)
         (provision '(xss-lock))
         (start #~(make-forkexec-constructor
                   (cons* #$(file-append xss-lock "/bin/xss-lock")
                          "--"
                          '#$%lock-cmd)
                   #:log-file #$(home-log-path "xss-lock")))
         (stop #~(make-kill-destructor))
         (documentation "don't touch my stuff"))
       (shepherd-service
         (inherit x11-respawn-config-shepherd-service)
         (provision '(oneko))
         (auto-start? #f)
         (start #~(make-forkexec-constructor
                   (list #$(file-append oneko-warn "/bin/oneko") "-dog")
                   #:log-file #$(home-log-path "oneko")))
         (stop #~(make-kill-destructor))
         (documentation "neko"))
       (shepherd-service
         (inherit x11-respawn-config-shepherd-service)
         (provision '(xpenguins))
         (start #~(make-forkexec-constructor
                   (list #$(file-append xpenguins "/bin/xpenguins")
                         "--defaults" "-n" "5" "-t" "Big Penguins" "--nomenu")
                   #:log-file #$(home-log-path "xpenguins")))
         (stop #~(make-kill-destructor))
         (documentation "xpenguins")))))))

(define-public %dance-commander-shepherd-service
  (simple-service
   'yggdrasill-shepherd home-shepherd-service-type
   (list
    (shepherd-service
      (inherit x11-respawn-config-shepherd-service)
      (provision '(synergyd))
      (start #~(make-forkexec-constructor
                (list #$(file-append synergy "/bin/synergy"))
                #:log-file #$(home-log-path "synergy")))
      (stop #~(make-kill-destructor))
      (documentation "can't be arsed to move IRL"))
    (shepherd-service
      (inherit x11-respawn-config-shepherd-service)
      (provision '(kdeconnectd))
      (start #~(make-forkexec-constructor
                (list #$(file-append kdeconnect "/bin/kdeconnectd"))
                #:log-file #$(home-log-path "kdeconnectd")))
      (stop #~(make-kill-destructor))
      (documentation "ET phone home")))))

(define-public %media-station-shepherd-service
  (service
   home-shepherd-service-type
   (home-shepherd-configuration
     (services
      (list
       (shepherd-service
         (inherit x11-respawn-config-shepherd-service)
         (provision '(picom))
         (start #~(make-forkexec-constructor
                   (list #$(file-append picom "/bin/picom")
                         "--backend=glx"
                         "--corner-radius=20" ;; --rounded-corners-exclude
                         "--opacity-rule=10:name *= 'oneko'")
                   #:log-file #$(home-log-path "picom")))
         (stop #~(make-kill-destructor))
         (documentation "bling"))
       (shepherd-service
         (inherit x11-respawn-config-shepherd-service)
         (provision '(xss-lock))
         (auto-start? #f)
         (start #~(make-forkexec-constructor
                   (cons* #$(file-append xss-lock "/bin/xss-lock")
                          "--"
                          '#$%lock-cmd)
                   #:log-file #$(home-log-path "xss-lock")))
         (stop #~(make-kill-destructor))
         (documentation "don't touch my stuff"))
       (shepherd-service
         (inherit x11-respawn-config-shepherd-service)
         (provision '(synergyc-yggdrasill))
         (start #~(make-forkexec-constructor
                   (list #$(file-append synergy "/bin/synergyc")
                         "-n" "media-station"
                         "-f" "yggdrasill.local")
                   #:log-file #$(home-log-path "synergy")))
         (stop #~(make-kill-destructor))
         (documentation "can't be arsed to move IRL"))
       (shepherd-service
         (inherit x11-respawn-config-shepherd-service)
         (provision '(synergyc-enterprise))
         (start #~(make-forkexec-constructor
                   (list #$(file-append synergy "/bin/synergyc")
                         "-n" "media-station"
                         "-f" "enterprise.local")
                   #:log-file #$(home-log-path "synergy")))
         (stop #~(make-kill-destructor))
         (documentation "can't be arsed to move IRL")))))))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; xsession

(define* (make-xsession #:key
                        (media-station? #f))
  (simple-service
   'xsession
   home-files-service-type
   `((".xsession"
      ,(program-file
        "xsession"
        #~(system
           (string-append
            "source ~/.bash_profile;"
            #$xhost "/bin/xhost +SI:localuser:$USER;"
            #$xset "/bin/xset r rate 400 30;"
            #$xsetroot "/bin/xsetroot -cursor_name left_ptr;"
            #$feh "/bin/feh --bg-scale '" #$%wallpaper "';"
            #$xrdb "/bin/xrdb -load ~/.Xresources;"
            "~/.x-config;"
            #$(if media-station?
                  #~(string-append #$xset "/bin/xset s off -dpms;")
                  #~(string-append #$xset "/bin/xset dpms 600 1200 0;"))
            "exec " #$emacs-exwm-custom-emacs "/bin/exwm")))))))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; dotfiles

(define-public %common-wonko-services ;; shell, emacs, dotfiles
  (cons*
   (service home-bash-service-type %wonko-bash-config)
   (simple-service 'dircolors home-shell-profile-service-type
                   (list
                    (mixed-text-file
                     "dircolors"
                     "eval $(dircolors -b ~/.config/dircolors/dircolors)\n")))
   (simple-service 'sourcing-extra-profiles home-shell-profile-service-type
                   (list
                    (bash-profile-source-profiles (profiles->names %profiles))))

   (simple-service 'emacsd-config-files
                   home-files-service-type
                   ;; end of project path prefix:
                   (let ((end (+ 1 (string-length %lambda-project))))
                     (map
                      (lambda (local-path)
                        ;; proj emacs.d -> home .emacs.d:
                        (let ((dest (string-append "." (substring local-path end))))
                          `(,dest
                            ,(local-file local-path))))
                      (append
                       (find-files (string-append %lambda-project "/emacs.d") "\\.el$")
                       (find-files (string-append %lambda-project
                                                  "/emacs.d/snippets"))))))

   (service home-gpg-agent-service-type
            (home-gpg-agent-configuration
              (default-cache-ttl (* 60 30))
              (max-cache-ttl (* 60 60 2))
              (pinentry-program
               (file-append pinentry-emacs "/bin/pinentry-emacs"))
              (ssh-support? #t)))

   (simple-service
    'xdg-user-directories-config-service
    home-xdg-user-directories-service-type
    (home-xdg-user-directories-configuration
      (desktop     "$HOME/desktop")
      (documents   "$HOME/documents")
      (download    "$HOME/downloads")
      (music       "$HOME/music")
      (pictures    "$HOME/pictures")
      (publicshare "$HOME/public")
      (templates   "$HOME/templates")
      (videos      "$HOME/videos")))

   (service home-dbus-service-type)

   (service
    (service-type
      (name 'home-xdg-desktop-portal)
      (extensions
       (list
        (service-extension
         home-profile-service-type
         (const (list xdg-desktop-portal
                      xdg-desktop-portal-gtk)))
        (service-extension
         home-xdg-configuration-files-service-type
         (const `(("xdg-desktop-portal/portals.conf"
                   ,(mixed-text-file "xdg-portals"
                                     "[preferred]\n"
                                     "default=gtk")))))))
      (default-value #f)
      (description "xdg portal")))

   (service home-pipewire-service-type)

   (simple-service
    'config-files
    home-files-service-type
    ;; exwm config is outside of .emacs.d:
    `((".exwm"
       ,(local-file
         (string-append %lambda-project "/emacs.d/exwm.el")))
      (".emacs.d/aliases"
       ,(plain-file "aliases"
                    (emacs-eshell-aliases-configuration %aliases)))
      ;; ssh:
      (".ssh/config"
       ,(local-file
         (string-append %lambda-project "/misc/ssh.config")))
      ;; utils:
      (".config/git/config"
       ,(local-file
         (string-append %lambda-project "/misc/gitconfig")))
      (".config/git/attributes"
       ,(local-file
         (string-append %lambda-project "/misc/gitattributes")))
      (".config/ripgrep/ripgreprc"
       ,(local-file
         (string-append %lambda-project "/misc/ripgreprc")))
      (".config/dircolors/dircolors"
       ,(local-file
         (string-append %lambda-project "/misc/dircolors")))
      (".config/vim/vimrc"
       ,(local-file
         (string-append %lambda-project "/misc/vimrc")))
      ;; my X stuff:
      (".config/picom/picom.conf"
       ,(mixed-text-file
         "picom.conf"
         "wintypes: {\n"
         ;; tooltip = { fade = true; shadow = true;
         ;;             opacity = 0.9; focus = true; full-shadow = false; };
         ;; dock = { shadow = false; clip-shadow-above = true; }
         "  utility = { opacity = 0.9 ;};\n"
         "  menu = { opacity = 0.9 ;};\n"
         "  popup_menu = { opacity = 0.9; };\n"
         "  dropdown_menu = { opacity = 0.9; };\n"
         "};"))
      (".config/kdeglobals"
       ,(file-append breeze "/share/color-schemes/BreezeDark.colors"))
      (".XCompose"
       ,(local-file
         (string-append %lambda-project "/misc/XCompose")))
      (".config/pantalaimon/pantalaimon.conf"
       ,(local-file
         (string-append %lambda-project "/misc/pantalaimon.conf")))
      (".config/Synergy/Synergy.conf"
       ,(local-file
         (string-append %lambda-project "/misc/Synergy.conf")))
      (".config/vlc/vlcrc"
       ,(local-file
         (string-append %lambda-project "/misc/vlcrc")))
      (".config/mpv/mpv.conf"
       ,(local-file
         (string-append %lambda-project "/misc/mpv.conf")))
      (".config/mpv/input.conf"
       ,(local-file
         (string-append %lambda-project "/misc/mpv-input.conf")))
      (".config/zathura/zathurarc"
       ,(mixed-text-file
         "zathurarc"
         "map [normal] H adjust_window best-fit\n"
         "map [normal] W adjust_window width\n"))))

   (simple-service 'guix-config-files
                   home-files-service-type
                   (map ;; there used to be more
                    (lambda (file)
                      `(,(string-append ".config/guix/" file)
                        ,(local-file
                          (string-append %lambda-project "/misc/guix-config/" file))))
                    '("shell-authorized-directories")))

   (simple-service 'guix-config-home-channels
                   home-files-service-type
                   (list
                    `(".config/guix/channels.scm"
                      ,(scheme-file
                        "channels.scm"
                        (let ((channels (@ (wonko systems) %channels)))
                          `(list
                            ,@(map (lambda (c)
                                     (channel->code
                                      (channel
                                        (inherit c)
                                        (commit #f))))
                                   channels)))))))


   (simple-service 'guix-manifests
                   home-files-service-type
                   (append
                    (map
                     (match-lambda*
                       (((profile manifest pinned))
                        `(,(string-append "local/share/guix/" profile "_manifest.scm")
                          ,(scheme-file
                            profile
                            (manifest->code
                             (packages->manifest manifest))))))
                     %profiles)
                    (map
                     (match-lambda*
                       (((profile manifest pinned))
                        `(,(string-append "local/share/guix/" profile "_pinned.scm")
                          ,(scheme-file
                            profile
                            pinned))))
                     %profiles)))

   (simple-service
    'guix-profiles-scripts
    home-files-service-type
    `(("local/bin/guix-extra-profiles-build"
       ,(program-file
         "_"
         (with-imported-modules
             '((wonko spock)
               (guix build utils))
           #~(begin
               (use-modules (wonko spock)
                            (srfi srfi-1)
                            (guix build utils))
               (let ((guix "~/.config/guix/current/bin/guix"))
                 (map (lambda (profile)
                        (display (spock-say
                                  (string-append "build PROFILE " profile))
                                 (current-error-port))
                        (system
                         (string-append guix " time-machine -C ~/local/share/guix/"
                                        profile "_pinned.scm"
                                        " -- package -m ~/local/share/guix/"
                                        profile "_manifest.scm"
                                        " -p " #$%guix-extra-profiles-dir  "/" profile)))
                      '#$(profiles->names %profiles)))))))))

   (simple-service
    'home-scripts
    home-files-service-type
    `(("local/bin/spock"
       ,(program-file
         "spock"
         (with-imported-modules
             '((wonko spock))
           #~(begin
               (use-modules
                (srfi srfi-1)
                (wonko spock))
               (let* ((args (drop (program-arguments) 1))
                      (greeting (if (equal? args '())
                                    "live long & prosper!"
                                    (string-concatenate
                                     (concatenate
                                      (zip args
                                           (circular-list " ")))))))
                 (display (spock-say greeting))
                 (newline))))))
      ("local/bin/git-add-remotes"
       ,(program-file
         "git-add-remotes"
         #~(begin
             (use-modules
              (srfi srfi-1)
              (srfi srfi-37)
              (ice-9 popen)
              (ice-9 textual-ports))
             (let* ((args (args-fold (cdr (program-arguments))
                                     (list (option '(#\p "push-remote") #t #f
                                                   (lambda (opt name arg acc)
                                                     (alist-cons 'push-remote arg acc)))
                                           (option '(#\f "fleet") #f #f
                                                   (lambda (opt name arg acc)
                                                     (alist-cons 'fleet #t acc)))
                                           (option '(#\l "lab") #f #f
                                                   (lambda (opt name arg acc)
                                                     (alist-cons 'lab #t acc)))
                                           (option '(#\h "hub") #f #f
                                                   (lambda (opt name arg acc)
                                                     (alist-cons 'hub #t acc)))
                                           (option '(#\b "berg") #f #f
                                                   (lambda (opt name arg acc)
                                                     (alist-cons 'berg #t acc)))
                                           (option '(#\r "repo") #t #f
                                                   (lambda (opt name arg acc)
                                                     (alist-cons 'repo arg acc))))
                                     (lambda (opt name arg loads)
                                       (error "Unrecognized option `~A'" name))
                                     (lambda (op loads)
                                       (cons op loads))
                                     '()))
                    (repo (or (assoc-ref args 'repo)
                              (getcwd)))
                    (name (basename repo))
                    (git #$(file-append git "/bin/git"))
                    (fleet-remotes '#$(fleet-names-from-hosts %fleet-hosts)))
               (chdir repo)
               (when (assoc-ref args 'fleet)
                 (map (lambda (rm)
                        (system
                         (string-append git " remote add " rm " " rm ".local:" repo))
                        (newline))
                      fleet-remotes)
                 (string-set! repo 0 #\@) ;; WARNING: don't use repo after this!
                 (system
                  (string-append git " remote add discovery-usb /mnt/discovery/_live/" repo)))
               (when (assoc-ref args 'lab)
                 (system
                  (string-append git " remote add lab git@gitlab.com:wonko7/" name)))
               (when (assoc-ref args 'hub)
                 (system
                  (string-append git " remote add hub git@github.com:wonko7/" name)))
               (when (assoc-ref args 'berg)
                 (system
                  (string-append git " remote add berg ssh://git@codeberg.org/wonko/" name)))
               (when (assoc-ref args 'push-remote)
                 (let* ((pipe (open-input-pipe
                               (string-append git " branch --show-current")))
                        (branch (string-drop-right (get-string-all pipe) 1))
                        (remote (assoc-ref args 'push-remote)))
                   (system
                    (string-append git " push -u " remote " " branch ":inbox-"
                                   "$HOSTNAME" ;; test this.
                                   "-" branch))))))))))

   (simple-service
    'home-run-folder home-run-on-first-login-service-type
    #~(let ((mkdir #$(file-append coreutils "/bin/mkdir")))
        (system (string-append
                 mkdir
                 " -p ~/.run/emacs/backups ~/.run/emacs/auto-saves ~/.run/log/"))))

   (service home-dicod-service-type
            (for-home
             (dicod-configuration
               (interfaces '("localhost"))
               (databases (cons*
                           %dicod-database:gcide
                           ;; can't get dico to load monolingual wiktionary :(
                           (dicod-database
                            (name "w-en")
                            (handler "dictorg")
                            (options '("database=/data/docs/books/dicos/en/w-en")))
                           (dicod-database
                            (name "w-fr")
                            (handler "dictorg")
                            (options '("database=/data/docs/books/dicos/fr/w-fr")))
                           (map
                            dicod-freedict-database
                            '("fra-eng" "eng-fra")))))))

   (service home-x11-service-type)
   (service home-unclutter-service-type
            (home-unclutter-configuration
              (idle-timeout 5)))

   %base-home-services))

(define* (make-font-dep-configs #:key
                                (feh-sz 15)
                                (kitty-sz 12)
                                (xres-sz 10)
                                (dunst-font-sz 12)
                                (dunst-width 300))
  (simple-service
   'config-files
   home-files-service-type
   `((".config/feh/themes"
      ,(let ((fsz (number->string feh-sz)))
         (mixed-text-file
          "feh_symlink_name_is_theme_name"
          "feh --borderless" ;; FIXME gexp %font ttf filename and use that:
          " --fontpath " "/run/current-system/fonts-profile/share/fonts/truetype/"
          " --menu-font " %font-feh "/" fsz
          " --font " %font-feh "/" fsz "\n")))
     (".config/kitty/kitty.conf"
      ,(let ((ksz (number->string kitty-sz)))
         (mixed-text-file
          "kitty.conf"
          "font_size " ksz "\n"
          "background " %background-colour "\n"
          "background_opacity 0.9\n")))
     (".Xresources"
      ,(plain-file "Xresources" (xresources-configuration %font xres-sz)))
     (".config/dunst/dunstrc"
      ,(plain-file "dunstrc"
                   (dunst-configuration %font dunst-font-sz dunst-width))))))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; vanilla

(define-public %vanilla-wonko-services
  (cons*
   (make-emacs-values-service)
   %vanilla-shepherd-wonko-service
   %common-shepherd-service
   (make-font-dep-configs)
   (make-xsession)
   %common-wonko-services))

(define-public %vanilla-wonko-home
  (home-environment
    (packages
     (append
      %emacs-world
      %ocaml-minimal
      %crypto-world
      %xorg-world
      %fonts-world
      %vcs-world
      %dev-world
      (list
       ;; services
       kdeconnect
       picom
       synergy
       dunst
       ;; yes also man pages plz
       man-db)))
    (services %vanilla-wonko-services)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; lowdpi

(define-public %lowdpi-wonko-services
  (cons*
   (make-emacs-values-service #:org-habit-preceding-days 20)
   %vanilla-shepherd-wonko-service
   %common-shepherd-service
   (make-font-dep-configs)
   (make-xsession)
   %common-wonko-services))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; highdpi

(define-public %highdpi-wonko-services
  (cons*
   (make-emacs-values-service
    #:font-size                          80
    #:modeline-height                    75
    #:org-agenda-tags-column             85
    #:org-habit-preceding-days           53
    #:window-divider-default-right-width 5)
   %vanilla-shepherd-wonko-service
   %common-shepherd-service
   (simple-service 'highdpi-bash home-bash-service-type
                   (home-bash-extension
                     (environment-variables
                      '(("GDK_SCALE" . "2")
                        ("QT_USE_PHYSICAL_DPI" . "1")
                        ("QT_SCALE_FACTOR" . "1")
                        ("GDK_DPI_SCALE" . "1.5")
                        ("XCURSOR_SIZE" . "64")))))
   (make-font-dep-configs #:feh-sz 20
                          #:kitty-sz 22
                          #:dunst-font-sz 8 #:dunst-width 175)
   (make-xsession)
   %common-wonko-services))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; media-station

(define-public %media-station-home-services
  (cons*
   (make-emacs-values-service #:font-size 240
                              #:theme "doom-outrun-electric")
   %media-station-shepherd-service
   %common-shepherd-service
   (simple-service 'media-bash home-bash-service-type
                   (home-bash-extension
                     (bashrc (list (mixed-text-file
                                    "media-umask"
                                    "umask 0002\n")))
                     (environment-variables
                      '(("DISPLAY" . ":11")
                        ("GDK_SCALE" . "3")
                        ("QT_SCALE_FACTOR" . "3")
                        ("XCURSOR_SIZE" . "64")))))
   (make-font-dep-configs #:feh-sz 30
                          #:xres-sz 20
                          #:dunst-font-sz 30
                          #:dunst-width 800)
   (make-xsession #:media-station? #t)
   %common-wonko-services))

(define-public %media-station-home
  (home-environment
    (inherit %vanilla-wonko-home)
    (services %media-station-home-services)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; tina

(define-public %tina-home
  (home-environment
    (services
     (list
      (simple-service 'x-config-files
                      home-files-service-type
                      `((".xsession"
                         ,(program-file
                           "xsession"
                           #~(system
                              (string-append
                               #$xfce4-session "/bin/startxfce4;"
                               "~/.x-config"))))))))
    (packages
     (append
      %fonts-world
      %xfce-world
      %web-world
      (list
       libreoffice
       hunspell
       hunspell-dict-fr-toutes-variantes
       hunspell-dict-en-us
       hunspell-dict-en-gb
       blueman
       pavucontrol
       man-db)))))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; minimal emacs debug

(define rewrite-emacs-input
  (package-input-rewriting `((,emacs-minimal . ,emacs))))

(define-public %emacs-debug-home
  (home-environment
    (packages (map rewrite-emacs-input
                   (append
                    %emacs-debug-world
                    %xorg-world
                    %fonts-world)))
    (services (cons*
               (simple-service
                'xsession
                home-files-service-type
                `((".xsession"
                   ,(program-file
                     "xsession"
                     #~(begin
                         (system
                          (string-append
                           "source ~/.bash_profile;"
                           #$xhost "/bin/xhost +SI:localuser:$USER;"
                           #$xset "/bin/xset r rate 400 30;"
                           #$xsetroot "/bin/xsetroot -cursor_name left_ptr;"
                           #$feh "/bin/feh --bg-scale '" #$%wallpaper "';"
                           #$xrdb "/bin/xrdb -load ~/.Xresources;"
                           "~/.x-config;"
                           #$xset "/bin/xset dpms 600 1200 0;"
                           "exec " #$(rewrite-emacs-input emacs-exwm-custom-emacs) "/bin/exwm")))))))
               %common-wonko-services))))
