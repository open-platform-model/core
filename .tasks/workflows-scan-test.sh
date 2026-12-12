#!/usr/bin/env bash
# Tests of the workflow scan: the tasks workflows:scan and
# workflows:scan:install, the scanner config .github/zizmor.yml and the
# workflow files. Run from anywhere with `task workflows:scan:test`.
#
# Offline. The scan cases run the pinned scanner from PATH on the fixture
# trees under .tasks/workflows-scan/testdata/, one tree for each case, and on
# the repository. The scan of the repository needs a git checkout: in a git
# root the scanner reads only the .github/ of the root, and elsewhere it also
# reads the fixture trees, which hold findings on purpose. The
# install cases put a stand-in for curl on PATH that hands over a prepared
# archive. The file cases read the files with mikefarah yq v4. Temporary
# files go to a mktemp folder that the script removes.
#
# It runs every case, prints one line for each, and exits 1 when a case fails.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 1

testdata=.tasks/workflows-scan/testdata
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

passed=0
failed=0

ok() {
	passed=$((passed + 1))
	printf 'PASS  %s\n' "$1"
}

bad() {
	failed=$((failed + 1))
	printf 'FAIL  %s: %s\n' "$1" "$2"
}

# first_line <output>: the first line of a task output that says something,
# for the FAIL line. Log lines of the scanner and the closing line of Task
# say nothing about the case.
first_line() {
	printf '%s\n' "$1" |
		grep -vE '^[[:space:]]*$|^[[:space:]]*INFO |^task: Failed to run task' |
		head -n 1
}

# scan_refused <case> <tree> <audit>: task workflows:scan on the fixture tree
# <tree> fails, and its output names the audit [<audit>] and the workflow file
# .github/workflows/<tree>.yml of the tree.
scan_refused() {
	local name="$1" tree="$2" audit="$3" out rc file
	file=".github/workflows/$tree.yml"
	out="$(task workflows:scan DIR="$testdata/$tree" 2>&1)"
	rc=$?
	if [[ $rc -eq 0 ]]; then
		bad "$name" "the scan of $tree passed, want a failure that names [$audit]"
	elif ! grep -qF "[$audit]" <<<"$out"; then
		bad "$name" "the scan of $tree failed (exit $rc) and its output names no [$audit]: $(first_line "$out")"
	elif ! grep -qF "$file" <<<"$out"; then
		bad "$name" "the output names [$audit] but not the workflow file $file"
	else
		ok "$name"
	fi
}

# The workflow scan: findings fail the task.

scan_refused "An action pinned by a tag is refused" action-at-tag unpinned-uses
scan_refused "A checkout that keeps its credential is refused" checkout-keeps-credential artipacked
scan_refused "An expression in a run script is refused" expression-in-run template-injection
scan_refused "A workflow of another repository at a tag is still refused" other-workflow-at-tag unpinned-uses
scan_refused "A token step with no permission is refused" token-no-permission github-app
scan_refused "A token step with an owner and no repository is refused" token-owner-no-repositories github-app

# The workflow scan: the one exception of the config holds.

name="The docs-kit workflow at a release tag is accepted"
out="$(task workflows:scan DIR="$testdata/docs-kit-at-tag" 2>&1)"
rc=$?
if [[ $rc -eq 0 ]]; then
	ok "$name"
else
	bad "$name" "the scan of docs-kit-at-tag failed (exit $rc): $(first_line "$out")"
fi

# The workflow scan: the repository itself.

name="The repository has no finding"
out="$(task workflows:scan 2>&1)"
rc=$?
if [[ $rc -eq 0 ]]; then
	ok "$name"
else
	# The finding lines of the scanner: the audit, and the file with its line.
	findings="$(printf '%s\n' "$out" |
		grep -E '^[a-z]+\[[^]]+\]:|^[[:space:]]*-->' |
		sed -E 's/^[[:space:]]+//' | tr '\n' ' ')"
	findings="${findings% }"
	[[ -z "$findings" ]] && findings="$(first_line "$out")"
	bad "$name" "the scan of the repository failed (exit $rc): $findings"
fi

# The workflow scan: a scanner of another version refuses to scan.

name="The scanner on PATH is another version"
other_bin="$tmp/other-version-bin"
mkdir -p "$other_bin"
install -m 0755 "$testdata/stand-ins/zizmor-other-version" "$other_bin/zizmor"
scan_log="$tmp/other-version-scans.log"
out="$(PATH="$other_bin:$PATH" STANDIN_ZIZMOR_LOG="$scan_log" \
	task workflows:scan DIR="$testdata/scanner-other-version" 2>&1)"
rc=$?
if [[ $rc -eq 0 ]]; then
	bad "$name" "the task passed with zizmor 0.0.0 on PATH"
elif [[ -s "$scan_log" ]]; then
	bad "$name" "the task ran the scanner of another version: zizmor $(head -n 1 "$scan_log")"
elif ! grep -qF 'task workflows:scan:install' <<<"$out"; then
	bad "$name" "the task failed (exit $rc) and its message names no \`task workflows:scan:install\`: $(first_line "$out")"
else
	ok "$name"
fi

# The scanner install, with a stand-in for curl that hands over an archive.

curl_bin="$tmp/curl-bin"
mkdir -p "$curl_bin"
install -m 0755 "$testdata/stand-ins/curl" "$curl_bin/curl"
pack="$tmp/pack"
mkdir -p "$pack"
install -m 0755 "$testdata/install-archive/zizmor" "$pack/zizmor"
archive="$tmp/zizmor-x86_64-unknown-linux-gnu.tar.gz"
tar -czf "$archive" -C "$pack" zizmor
archive_sha256="$(sha256sum "$archive" | cut -d ' ' -f 1)"

name="The downloaded archive matches the pin"
dest="$tmp/install-match"
out="$(PATH="$curl_bin:$PATH" STANDIN_CURL_ARCHIVE="$archive" STANDIN_CURL_LOG="$tmp/curl-match.log" \
	task workflows:scan:install DIR="$dest" ZIZMOR_SHA256="$archive_sha256" 2>&1)"
rc=$?
if [[ $rc -ne 0 ]]; then
	bad "$name" "the install failed (exit $rc) with ZIZMOR_SHA256 set to the sha256 of the archive: $(first_line "$out")"
elif [[ ! -f "$dest/zizmor" ]]; then
	bad "$name" "the install passed and the target folder holds no zizmor"
elif ! cmp -s "$dest/zizmor" "$pack/zizmor"; then
	bad "$name" "the target folder holds a zizmor that is not the one of the archive"
else
	ok "$name"
fi

name="The downloaded archive does not match the pin"
dest="$tmp/install-mismatch"
curl_log="$tmp/curl-mismatch.log"
out="$(PATH="$curl_bin:$PATH" STANDIN_CURL_ARCHIVE="$archive" STANDIN_CURL_LOG="$curl_log" \
	task workflows:scan:install DIR="$dest" 2>&1)"
rc=$?
if [[ $rc -eq 0 ]]; then
	bad "$name" "the install passed with an archive that is not the one of the pin"
elif [[ ! -s "$curl_log" ]]; then
	bad "$name" "the install failed (exit $rc) before it got the archive: $(first_line "$out")"
elif [[ -e "$dest/zizmor" ]]; then
	bad "$name" "the install failed and the target folder still holds zizmor"
else
	ok "$name"
fi

# The workflow and config files.

name="The config holds no other exception"
config=.github/zizmor.yml
want='{"rules":{"unpinned-uses":{"config":{"policies":{"open-platform-model/docs-kit/*":"ref-pin"}}}}}'
if [[ ! -f "$config" ]]; then
	bad "$name" "$config does not exist"
elif ! got="$(yq -o=json -I=0 '.' "$config" 2>&1)"; then
	bad "$name" "yq cannot read $config: $got"
elif [[ "$got" != "$want" ]]; then
	bad "$name" "$config holds $got, want $want"
else
	ok "$name"
fi

name="No workflow carries an ignore comment"
hits="$(grep -rnF -- 'zizmor: ignore' .github/workflows/ 2>&1)"
rc=$?
if [[ $rc -eq 0 ]]; then
	bad "$name" "$(printf '%s\n' "$hits" | tr '\n' ' ')"
elif [[ $rc -ne 1 ]]; then
	bad "$name" "cannot search .github/workflows/: $hits"
else
	ok "$name"
fi

name="The required job installs the scanner and runs the scanner tests"
ci=.github/workflows/ci.yml
# The indexes of the steps of the job ci: the wiring step, and the steps
# whose run script runs the install task or the test task.
step_indexes() {
	yq ".jobs.ci.steps | to_entries | .[] | select($1) | .key" "$ci"
}
wiring="$(step_indexes '.value.name == "Verify the cascade wiring"' | head -n 1)"
mapfile -t installs < <(step_indexes '(.value.run // "") | test("(^|\\s)task workflows:scan:install(\\s|$)")')
mapfile -t tests < <(step_indexes '(.value.run // "") | test("(^|\\s)task workflows:scan:test(\\s|$)")')
install_step=""
test_step=""
if [[ -n "$wiring" ]]; then
	for i in "${installs[@]}"; do
		if ((i > wiring)); then
			install_step="$i"
			break
		fi
	done
fi
if [[ -n "$install_step" ]]; then
	for i in "${tests[@]}"; do
		if ((i > install_step)); then
			test_step="$i"
			break
		fi
	done
fi
if [[ -z "$wiring" ]]; then
	bad "$name" "the job ci of $ci has no step \"Verify the cascade wiring\""
elif [[ -z "$install_step" ]]; then
	bad "$name" "no step after \"Verify the cascade wiring\" runs \`task workflows:scan:install\`"
elif [[ -z "$test_step" ]]; then
	bad "$name" "no step after the install step runs \`task workflows:scan:test\`"
else
	ok "$name"
fi

name="The required job scans the repository"
# The task name as a whole word: a step that runs workflows:scan:test or
# workflows:scan:install does not run workflows:scan.
mapfile -t scan_tests < <(step_indexes '(.value.run // "") | test("(^|\\s)task workflows:scan:test(\\s|$)")')
mapfile -t scans < <(step_indexes '(.value.run // "") | test("(^|\\s)task workflows:scan(\\s|$)")')
scan_step=""
if ((${#scan_tests[@]} > 0)); then
	for i in "${scans[@]}"; do
		if ((i > scan_tests[0])); then
			scan_step="$i"
			break
		fi
	done
fi
if ((${#scan_tests[@]} == 0)); then
	bad "$name" "no step of the job ci of $ci runs \`task workflows:scan:test\`"
elif [[ -z "$scan_step" ]]; then
	if ((${#scans[@]} > 0)); then
		bad "$name" "the job ci runs \`task workflows:scan\` in the steps #${scans[*]}, but in none after the step #${scan_tests[0]} that runs \`task workflows:scan:test\`"
	else
		bad "$name" "no step of the job ci of $ci runs \`task workflows:scan\` after the step #${scan_tests[0]} that runs \`task workflows:scan:test\`"
	fi
else
	ok "$name"
fi

# The lines of the workflow files: every file under .github/workflows/.

mapfile -t workflows < <(find .github/workflows -maxdepth 1 -type f \( -name '*.yml' -o -name '*.yaml' \) | sort)

# The opening of a GitHub expression, kept out of the quoted yq programs.
open='$''{{'

# steps <file> <condition> [<extra>]: one line for each step of <file> for
# which the yq condition <condition> holds. The condition reads the entry of
# the step: .value is the step, .key its index. The line holds, split by
# tabs, the label "job <job>, step <name>" (a step with no name is
# "#<index>"), the key of the job, the index of the step, and the yq string
# <extra> when it is given. The yq programs read the variable OPEN, the
# opening of a GitHub expression.
steps() {
	local extra='""'
	[[ $# -ge 3 ]] && extra="\"	\" + ($3)"
	OPEN="$open" yq '(.jobs // {}) | to_entries | .[] | .key as $job | (.value.steps // []) | to_entries | .[]
		| select('"$2"')
		| "job " + $job + ", step " + (.value.name // ("#" + (.key | tostring)))
			+ "	" + $job + "	" + (.key | tostring) + '"$extra" "$1"
}

# join <items...>: the items on one line, split by "; ".
join() {
	local out="$1" item
	shift
	for item in "$@"; do
		out+="; $item"
	done
	printf '%s' "$out"
}

name="No run script of the repository holds an expression"
problems=()
scripts=0
for f in "${workflows[@]}"; do
	if ! out="$(steps "$f" '.value | has("run")' 2>&1)"; then
		problems+=("yq cannot read $f: $out")
		continue
	fi
	[[ -n "$out" ]] && scripts=$((scripts + $(printf '%s\n' "$out" | wc -l)))
	mapfile -t found < <(steps "$f" '(.value.run // "") | contains(strenv(OPEN))' | cut -f 1)
	for step in "${found[@]}"; do
		problems+=("$f $step holds \${{ in its run script")
	done
done
if ((${#workflows[@]} == 0)); then
	bad "$name" "found no workflow file under .github/workflows/"
elif ((${#problems[@]} > 0)); then
	bad "$name" "$(join "${problems[@]}")"
elif ((scripts == 0)); then
	bad "$name" "found no run script under .github/workflows/"
else
	ok "$name"
fi

name="The registry logins read the token and the user from the environment"
# The values of the env, with the spaces taken out.
want_token="${open}secrets.GITHUB_TOKEN}}"
want_user="${open}github.actor}}"
problems=()
for f in .github/workflows/release.yml .github/workflows/branch-publish.yml; do
	if ! out="$(steps "$f" '.value.name == "Login to GHCR"' 2>&1)"; then
		problems+=("yq cannot read $f: $out")
		continue
	fi
	if [[ -z "$out" ]]; then
		problems+=("$f holds no step \"Login to GHCR\"")
		continue
	fi
	while IFS=$'\t' read -r step job index; do
		script="$(J="$job" I="$index" yq '.jobs[strenv(J)].steps[env(I)].run // ""' "$f")"
		token_var=""
		user_var=""
		while IFS=$'\t' read -r key value; do
			[[ -z "$key" ]] && continue
			value="${value//[[:space:]]/}"
			[[ "$value" == "$want_token" ]] && token_var="$key"
			[[ "$value" == "$want_user" ]] && user_var="$key"
		done < <(J="$job" I="$index" yq '(.jobs[strenv(J)].steps[env(I)].env // {}) | to_entries | .[] | .key + "	" + (.value | tostring)' "$f")
		if [[ -z "$token_var" ]]; then
			problems+=("$f $step: its env holds no value \${{ secrets.GITHUB_TOKEN }}")
		elif ! grep -qE "\\\$\{?${token_var}([^A-Za-z0-9_]|\$)" <<<"$script"; then
			problems+=("$f $step: its run script does not name the token as the shell variable $token_var")
		fi
		if [[ -z "$user_var" ]]; then
			problems+=("$f $step: its env holds no value \${{ github.actor }}")
		elif ! grep -qE "\\\$\{?${user_var}([^A-Za-z0-9_]|\$)" <<<"$script"; then
			problems+=("$f $step: its run script does not name the user as the shell variable $user_var")
		fi
		if [[ "$script" == *"$open"* ]]; then
			problems+=("$f $step: its run script holds \${{")
		fi
	done <<<"$out"
done
if ((${#problems[@]} > 0)); then
	bad "$name" "$(join "${problems[@]}")"
else
	ok "$name"
fi

name="Every checkout of the repository drops its credential"
problems=()
checkouts=0
is_checkout='(.value.uses // "") | test("^actions/checkout@")'
for f in "${workflows[@]}"; do
	if ! out="$(steps "$f" "$is_checkout" 2>&1)"; then
		problems+=("yq cannot read $f: $out")
		continue
	fi
	[[ -n "$out" ]] && checkouts=$((checkouts + $(printf '%s\n' "$out" | wc -l)))
	mapfile -t found < <(steps "$f" "($is_checkout) and ((.value.with.\"persist-credentials\" | tostring) != \"false\")" | cut -f 1)
	for step in "${found[@]}"; do
		problems+=("$f $step holds no persist-credentials: false in its with")
	done
done
if ((${#problems[@]} > 0)); then
	bad "$name" "$(join "${problems[@]}")"
elif ((checkouts == 0)); then
	bad "$name" "found no step that uses actions/checkout under .github/workflows/"
else
	ok "$name"
fi

name="Both install steps name the same exact version"
problems=()
versions=()
installers=()
for f in "${workflows[@]}"; do
	if ! out="$(steps "$f" '(.value.uses // "") | test("^go-task/setup-task@")' '.value.with.version | tostring' 2>&1)"; then
		problems+=("yq cannot read $f: $out")
		continue
	fi
	[[ -z "$out" ]] && continue
	installers+=("$f")
	while IFS=$'\t' read -r step _ _ version; do
		if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
			problems+=("$f $step names the version $version, want MAJOR.MINOR.PATCH")
		fi
		versions+=("$version")
	done <<<"$out"
done
for f in .github/workflows/ci.yml .github/workflows/branch-publish.yml; do
	if [[ " ${installers[*]} " != *" $f "* ]]; then
		problems+=("$f holds no step that uses go-task/setup-task")
	fi
done
mapfile -t distinct < <(printf '%s\n' "${versions[@]}" | sort -u)
if ((${#problems[@]} == 0 && ${#distinct[@]} > 1)); then
	problems+=("the install steps name more than one version: $(join "${distinct[@]}")")
fi
if ((${#problems[@]} > 0)); then
	bad "$name" "$(join "${problems[@]}")"
else
	ok "$name"
fi

name="The token step names its repository and its two permissions"
release=.github/workflows/release.yml
# The values of the with, with the spaces taken out.
want_owner="${open}github.repository_owner}}"
want_repositories="${open}github.event.repository.name}}"
problems=()
token_steps=0
if ! out="$(steps "$release" '(.value.uses // "") | test("^actions/create-github-app-token@")' 2>&1)"; then
	problems+=("yq cannot read $release: $out")
	out=""
fi
while IFS=$'\t' read -r step job index; do
	[[ -z "$step" || "$job" != "release-please" ]] && continue
	token_steps=$((token_steps + 1))
	owner=""
	repositories=""
	contents=""
	pull_requests=""
	others=()
	while IFS=$'\t' read -r key value; do
		[[ -z "$key" ]] && continue
		case "$key" in
		owner) owner="${value//[[:space:]]/}" ;;
		repositories) repositories="${value//[[:space:]]/}" ;;
		permission-contents) contents="$value" ;;
		permission-pull-requests) pull_requests="$value" ;;
		permission-*) others+=("$key: $value") ;;
		esac
	done < <(J="$job" I="$index" yq '(.jobs[strenv(J)].steps[env(I)].with // {}) | to_entries | .[] | .key + "	" + (.value | tostring)' "$release")
	if [[ "$owner" != "$want_owner" ]]; then
		problems+=("$release $step: its with holds owner: ${owner:-(none)}, want owner: \${{ github.repository_owner }}")
	fi
	if [[ "$repositories" != "$want_repositories" ]]; then
		problems+=("$release $step: its with holds repositories: ${repositories:-(none)}, want repositories: \${{ github.event.repository.name }}")
	fi
	if [[ "$contents" != "write" ]]; then
		problems+=("$release $step: its with holds permission-contents: ${contents:-(none)}, want write")
	fi
	if [[ "$pull_requests" != "write" ]]; then
		problems+=("$release $step: its with holds permission-pull-requests: ${pull_requests:-(none)}, want write")
	fi
	if ((${#others[@]} > 0)); then
		problems+=("$release $step: its with holds another permission: $(join "${others[@]}")")
	fi
done <<<"$out"
if ((${#problems[@]} == 0 && token_steps == 0)); then
	problems+=("the job release-please of $release holds no step that uses actions/create-github-app-token")
fi
if ((${#problems[@]} > 0)); then
	bad "$name" "$(join "${problems[@]}")"
else
	ok "$name"
fi

name="The check task runs the scanner tests and the scan"
taskfile=Taskfile.yml
# runs_directly <task>: one line for each task that <task> of Taskfile.yml
# runs itself: a deps entry, a "task:" entry of its cmds, or a task that a
# shell command of its cmds starts with `task <name>`.
runs_directly() {
	T="$1" yq '(.tasks[strenv(T)] // {}) | ((.deps // []) + (.cmds // [])) | .[]
		| select(tag == "!!map" and has("task")) | .task' "$taskfile"
	T="$1" yq '((.tasks[strenv(T)] // {}).deps // []) | .[] | select(tag == "!!str")' "$taskfile"
	T="$1" yq '((.tasks[strenv(T)] // {}).cmds // []) | .[]
		| (select(tag == "!!str"), (select(tag == "!!map" and has("cmd")) | .cmd))' "$taskfile" |
		grep -oE '(^|[[:space:];&|(])task[[:space:]]+[A-Za-z0-9_][A-Za-z0-9:_-]*' |
		awk '{ print $NF }'
}
# runs <task>: every task that <task> runs, directly or through another task.
runs() {
	local -A seen=()
	local queue=("$1") current next
	while ((${#queue[@]} > 0)); do
		current="${queue[0]}"
		queue=("${queue[@]:1}")
		while IFS= read -r next; do
			next="${next#:}"
			[[ -z "$next" || -n "${seen[$next]:-}" ]] && continue
			seen[$next]=1
			queue+=("$next")
		done < <(runs_directly "$current")
	done
	[[ ${#seen[@]} -gt 0 ]] && printf '%s\n' "${!seen[@]}" | sort
}
problems=()
for t in check check:base check:commit; do
	if [[ "$(T="$t" yq '.tasks | has(strenv(T))' "$taskfile" 2>&1)" != "true" ]]; then
		problems+=("$taskfile holds no task $t")
	fi
done
if ((${#problems[@]} == 0)); then
	mapfile -t check_runs < <(runs check)
	for want in workflows:scan:test workflows:scan; do
		if [[ " ${check_runs[*]} " != *" $want "* ]]; then
			problems+=("the check task does not run $want (it runs: $(join "${check_runs[@]:-nothing}"))")
		fi
	done
	for t in check:base check:commit; do
		mapfile -t t_runs < <(runs "$t")
		for unwanted in workflows:scan:test workflows:scan; do
			if [[ " ${t_runs[*]} " == *" $unwanted "* ]]; then
				problems+=("the $t task runs $unwanted, directly or through another task")
			fi
		done
	done
fi
if ((${#problems[@]} > 0)); then
	bad "$name" "$(join "${problems[@]}")"
else
	ok "$name"
fi

printf 'workflows scan tests: %d passed, %d failed\n' "$passed" "$failed"
((failed == 0))
