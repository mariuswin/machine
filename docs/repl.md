# Talking to the running desktop

Every part is a Guile program with a REPL. **Alt+R** in Hubert opens it;
`,to gliver`, `,to page` and `,to services` (your Shepherd) turn to the
other parts and `,to hubert` back. From a terminal or a script:

```sh
schemium repl gliver                     # a prompt; Ctrl+D leaves
schemium repl page '(length (all-pages))'
schemium repl services < changes.scm     # each expression in the file
```

An expression in Hubert can use the other parts with `in`:

```scheme
(when (in 'services (service-running? (lookup-service 'backup)))
  (in 'gliver (container-split-vertical)))
```

`,source NAME` shows how a function is defined, `,doc NAME` what it does,
`,apropos TEXT` finds names. A definition replaces the running one at once
and lasts until that part ends; put it in the part's `init.scm` to keep it.
