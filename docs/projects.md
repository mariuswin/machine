# Project environments

Guix loads a project's `manifest.scm` or `guix.scm` with `guix shell`.
`dev` runs a command in it from anywhere in the project, without
authorizing the folder:

```sh
dev make test        # in the project's environment
dev                  # bash in it
touch .fhs           # mark a project that needs /lib64 (npm, workerd)
echo '--share=~/.npm' >> .fhs
dev npx wrangler dev # now in a container with a usual file system layout
```
