# zsh does not read ~/.bashrc, so the folders that hold codex, opencode and mise's tools are added here.
for dir in ~/.local/share/mise/shims ~/.opencode/bin ~/.local/bin; do
    [[ -d $dir ]] && path=($dir ${path:#$dir})
done
unset dir
