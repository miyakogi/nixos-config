# in zellij, ctrl-d should delete a character instead of sending EOF
if set -q ZELLIJ
  bind ctrl-d delete-char
end

# Neovim cannot read odango's terminfo (larger than unibilium's 4 KiB buffer),
# so reset the cursor style to the terminal default on exit.
if test "$TERM" = xterm-odango
  set -gx NVIM_TERMDEFS '{"reset_cursor_style":"\u001b[0 q"}'
end

# ls color setting
set -x LS_COLORS 'di=01;34:ln=01;35:so=01;32:ex=01;31:bd=46;34:cd=46;34:su=41;30:sg=46;30:tw=42;30:ow=43;30'

# image viewer
switch $TERM
  case kitty xterm-ghostty xterm-rio
    alias img="kitten icat"
  case wezterm
    alias img="wezterm imgcat"
end

# load machine local setting
if test -f ~/.config/fish/local.fish
  source ~/.config/fish/local.fish
end
