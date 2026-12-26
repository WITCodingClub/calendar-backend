#!/usr/bin/env bash
# SessionStart hook: make the Bash tool's shell predictable. Claude Code loads
# the user's own zsh setup, so an alias or a zsh default can break a command
# that is correct in a plain shell. The file named in CLAUDE_ENV_FILE is read
# before each Bash command.
#
# - An alias of one or two letters (`g` for git) makes `g() { ... }` a parse
#   error, so a helper function in a script fails.
# - zsh stops the whole command when an unquoted glob matches nothing, for
#   example `grep -r x --include=*.rb`. With no_nomatch the text stays as it is,
#   which is what bash does.
# - `cat` and `ls` are often other programs (bat, eza) with other flags.
#
# Aliases that ask before they overwrite or delete (cp, mv, rm, ln) stay.
[ -n "${CLAUDE_ENV_FILE:-}" ] || exit 0
cat >>"$CLAUDE_ENV_FILE" <<'SH'
if [ -n "${ZSH_VERSION:-}" ]; then
  setopt no_nomatch
  for _a in ${(k)aliases}; do
    case $_a in
      cp | mv | rm | ln) ;; # these ask first: keep them
      ? | ?? | cat | ls) unalias -- "$_a" ;;
    esac
  done
  unset _a
fi
:
SH
