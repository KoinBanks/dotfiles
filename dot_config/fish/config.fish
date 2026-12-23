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
		set -l function_name (string replace -r '\\.ts$' '' (path basename "$script"))
		functions -e "$function_name" 2>/dev/null
		eval "function $function_name; bun run '$script' \$argv; end"
end

