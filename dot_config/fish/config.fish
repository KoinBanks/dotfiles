if status is-interactive
end

# pnpm
set -gx PNPM_HOME "/home/patrik/.local/share/pnpm"
if not string match -q -- "$PNPM_HOME/bin" $PATH
  set -gx PATH "$PNPM_HOME/bin" $PATH
end
# pnpm end

for script in ~/scripts/*.ts
		string match -q '*.d.ts' "$script"; and continue
		test -f "$script"; or continue
		set -l function_name (string replace -r '\\.notls\\.ts$|\\.ts$' '' (path basename "$script"))
		functions -e "$function_name" 2>/dev/null
		set -l runner 'bun run'
		string match -q '*.notls.ts' "$script"; and set runner 'env NODE_TLS_REJECT_UNAUTHORIZED=0 bun run'
		eval "function $function_name; $runner '$script' \$argv; end"
end
