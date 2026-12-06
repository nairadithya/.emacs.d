;; -*- lexical-binding: t; -*-
(use-package agent-shell
    :ensure t
    :hook
    (agent-shell-mode . (lambda () (setq-local select-active-regions nil)))
    :ensure-system-package
    ((pi . "npm install -g --ignore-scripts @earendil-works/pi-coding-agent")
     (pi-acp . "npm install -g pi-acp")))

(provide 'agents)
