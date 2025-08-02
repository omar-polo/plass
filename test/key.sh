#!/bin/sh

. ./common.sh

test_alice_can_see_entry() {
	echo 123 > $tmpdir/stdout.expected
	runas alice $plass cat secret > $tmpdir/stdout
	if ! docmp "entry content" "$tmpdir/stdout" "$tmpdir/stdout.expected"; then
		return 1
	fi
}

test_bob_cannot_see_entry() {
	runas bob $plass cat secret > $tmpdir/stdout 2>/dev/null
	if [ $? -eq 0 ]; then
		warn "bob can read alice' stuff?!?"
		return 1
	fi

	if ! docmp "stdout" "$tmpdir/stdout" /dev/null; then
		return 1
	fi
}

test_add_bob_to_alice_store() {
	#set -x
	runas alice $plass key add $(cat "$tmpdir/bob.fpr") 2>&1 | \
		grep -v '^Created commit' > $tmpdir/stdout

	cat <<EOF > $tmpdir/stdout.expected
reencrypting secret.gpg
M  .gpg-id
M  secret.gpg
EOF
	if ! docmp "key add output" "$tmpdir/stdout" "$tmpdir/stdout.expected"; then
		return 1
	fi

	runas bob $plass cat secret > $tmpdir/stdout 2>/dev/null
	if [ $? -ne 0 ]; then
		warn "bob cannot read alice' stuff?!?"
		return 1
	fi

	echo 123 > $tmpdir/stdout.expected
	if ! docmp "cat secret output" "$tmpdir/stdout" "$tmpdir/stdout.expected"; then
		return 1
	fi
}

test_charlie_cant_still_read_alice_store() {
	runas charlie $plass cat secret > $tmpdir/stdout 2>/dev/null
	if [ $? -eq 0 ]; then
		warn "charlie can read alice' stuff?!?"
		return 1
	fi

	if ! docmp "stdout" "$tmpdir/stdout" /dev/null; then
		return 1
	fi
}

test_key_list() {
	if ! runas alice $plass key list >$tmpdir/stdout; then
		warn "failed to key list"
		cat "$tmpdir/wt/.gpg-id" >&2
		return 1
	fi

	alice=$(cat "$tmpdir/alice.fpr")
	bob=$(cat "$tmpdir/bob.fpr")

	cat <<EOF > $tmpdir/stdout.expected
$alice alice@example.org
$bob bob@example.org
EOF

	if ! docmp "key list output" "$tmpdir/stdout" "$tmpdir/stdout.expected"; then
		return 1
	fi
}

setup
runtest test_alice_can_see_entry
runtest test_bob_cannot_see_entry
runtest test_add_bob_to_alice_store
runtest test_charlie_cant_still_read_alice_store
runtest test_key_list
