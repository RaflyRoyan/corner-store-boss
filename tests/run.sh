#!/usr/bin/env bash
# Menjalankan semua test, satu proses per berkas secara paralel.
# Batasi dengan nama berkas atau test:
#   bash tests/run.sh test_shop.gd test_pacing.gd:test_class_times
# Set GODOT jika godot tidak ada di PATH.
cd "$(dirname "$0")/.." || exit 1
godot="${GODOT:-$(command -v godot || ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/Godot_*_console.exe 2>/dev/null | tail -1)}"
"$godot" --headless --path . --import >/dev/null 2>&1

files=("$@")
if [ ${#files[@]} -eq 0 ]; then
	for path in tests/test_*.gd; do
		name=$(basename "$path")
		case $name in
		test_case.gd) ;;
		test_pacing.gd)
			# Lambat, jadi setiap test mendapat proses sendiri.
			for test in $(sed -n 's/^func \(test_[a-z0-9_]*\).*/\1/p' "$path"); do
				files=("$name:$test" "${files[@]}")
			done
			;;
		*) files+=("$name") ;;
		esac
	done
fi
logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT
export godot logs
# Nama log memakai "_" karena ":" tidak boleh ada di nama berkas Windows.
# Paling banyak 6 proses sekaligus.
printf '%s\n' "${files[@]}" | xargs -P 6 -I{} sh -c \
	'"$godot" --headless --path . -s tests/run_tests.gd -- "{}" >"$logs/$(echo "{}" | tr : _).log" 2>&1; echo $? >"$logs/$(echo "{}" | tr : _).exit"'

passed=0
failed=0
for file in "${files[@]}"; do
	log="$logs/${file//:/_}"
	summary=$(grep -E '^[0-9]+ passed, [0-9]+ failed' "$log.log" | tail -1)
	if [ -z "$summary" ] || [ "$(cat "$log.exit" 2>/dev/null)" != 0 ]; then
		echo "== $file"
		cat "$log.log"
	fi
	if [ -z "$summary" ]; then
		failed=$((failed + 1))
		continue
	fi
	read -r p _ f _ <<<"$summary"
	passed=$((passed + p))
	failed=$((failed + f))
done
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
