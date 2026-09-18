(define-module (wonko packages terminals)
  #:use-module (gnu)
  #:use-module (gnu packages terminals)
  #:use-module (ice-9 format)
  #:use-module (ice-9 match)
  #:use-module (srfi srfi-1)
  #:use-module (srfi srfi-11)
  #:use-module (guix build utils)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix utils))

(define-public kmscon-with-conf
  (package
    (inherit kmscon)
    (name "kmscon-with-conf")
    (arguments (list
                #:phases
                #~(modify-phases (@ (guix build meson-build-system) %standard-phases)
                    (add-after 'install 'install-conf
                      (lambda* (#:key outputs #:allow-other-keys)
                        (use-modules (srfi srfi-1))
                        (let* ((out (assoc-ref outputs "out"))
                               (conf-dir (string-append out "/etc/kmscon")))
                          (mkdir-p conf-dir)
                          (with-output-to-file (string-append conf-dir "/kmscon.conf")
                            (lambda _
                              (display
                               (apply string-append
                                      (apply append
                                             (zip '("issue"
                                                    "palette=custom"
                                                    "palette-black=0,0,0"
                                                    "palette-red=205,0,0"
                                                    "palette-green=0,250,0"
                                                    "palette-yellow=205,205,0"
                                                    "palette-blue=0,0,238"
                                                    "palette-magenta=205,0,205"
                                                    "palette-cyan=0,205,205"
                                                    "palette-light-grey=229,229,229"
                                                    "palette-dark-grey=127,127,127"
                                                    "palette-light-red=255,0,0"
                                                    "palette-light-green=0,255,0"
                                                    "palette-light-yellow=255,255,0"
                                                    "palette-light-blue=92,92,255"
                                                    "palette-light-magenta=255,0,255"
                                                    "palette-light-cyan=0,255,255"
                                                    "palette-white=255,255,255"
                                                    "palette-foreground=50,205,50"
                                                    "palette-background=0,16,0")
                                                  (circular-list "\n")))))))))))))))
