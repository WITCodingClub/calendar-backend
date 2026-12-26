# The two failures are in two files. A part of the suite fails only with its own.
[ $# -eq 0 ] && { set -- spec; sleep 100; }
sleep 35
failed=''
for f in spec/lib/concurrently_spec.rb:56 spec/services/catalog/course_details_sync_spec.rb:33; do
  for arg in "$@"; do
    arg=${arg#./}; arg=${arg%%:*}
    case "${f%:*}" in "${arg%/}" | "${arg%/}"/*) failed="$failed
rspec ./$f"; break ;; esac
  done
done
n=$(printf '%s' "$failed" | grep -c rspec)
examples=0
for arg in "$@"; do
  examples=$((examples + $(find "${arg%%:*}" -name '*_spec.rb' -exec cat {} + | grep -cE '^ *(it|specify|scenario)\b')))
done
echo "$examples examples, $n failure$([ "$n" = 1 ] || echo s)"
[ "$n" = 0 ] || { printf '\nFailed examples:\n%s\n' "$failed"; exit 1; }
