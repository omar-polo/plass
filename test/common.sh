# common routines

plass=$(realpath ../plass)
if [ "$PLASS" ]; then
	plass="$PLASS"
fi

tmpdir=$(mktemp -d)
users='alice bob charlie'

trap cleanup EXIT

setup() {
	for u in $users; do
		install -d -m 0700 "$tmpdir/$u"

		runas $u gpg -q --batch --passphrase '' \
		      --quick-generate-key $u@example.org default default 1y

		runas $u gpg -q --list-secret-keys --with-colons | \
			awk -F: '/fpr/{print $--NF; exit}' \
			    > $tmpdir/$u.fpr

		runas $u gpg --output "$tmpdir/$u.pub" --export \
			    --armor $u@example.org
	done

	for u in $users; do
		for t in $users; do
			test $u = $t && continue
			runas $u gpg -q --import "$tmpdir/$t.pub"
		done
	done

	set -e

	gotadmin init "$tmpdir/repo"
	mkdir "$tmpdir/wip"
	cp "$tmpdir/alice.fpr" "$tmpdir/wip/.gpg-id"
	got import -r "$tmpdir/repo" -m 'initial commit' "$tmpdir/wip" >/dev/null
	rm -r "$tmpdir/wip"
	got checkout -q "$tmpdir/repo" "$tmpdir/wt" >/dev/null

	# this has to be persisted across the test suite
	export PLASS_STORE="$tmpdir/wt"

	echo 123 | runas alice $plass tee secret >/dev/null 2>&1

	set +e
}

# runas whom command ...
runas() {
	whom=$1
	shift
	env GNUPGHOME="$tmpdir/$whom" $@
}

runtest() {
	echo "running $1..."
	$@
	code=$?
	if [ $code -eq 0 ]; then
		echo '   ok!'
	else
		echo '   failed!'
	fi
	return $code
}

docmp() {
	if ! cmp "$2" "$3"; then
		warn "checking $1; unexpected difference"
		diff -u "$2" "$3"
		return 1
	fi
}

warn() {
	echo $@ >&2
}

cleanup() {
	for u in $users; do
		runas $u gpgconf --kill gpg-agent
	done
	rm -rf "$tmpdir"
}
