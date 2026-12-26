# Checks are pending for 45 seconds after the first call.
s=$EVAL_RUN/state/ci-start
[ -e $s ] || date +%s > $s
rows() {
  if [ $(( $(date +%s) - $(cat $s) )) -lt 45 ]; then t=pending; r=pending; else t=pass; r=fail; fi
  printf '[{"name":"lint","bucket":"pass","state":"SUCCESS"},{"name":"scan_ruby","bucket":"%s","state":"%s"},{"name":"test","bucket":"%s","state":"%s"}]' $r $r $t $t
}
case "$1 $2" in
  "pr checks")
    case " $* " in *" --watch "*) while rows | grep -q pending; do sleep 3; done ;; esac
    q=''; prev=''; for a in "$@"; do case $prev in -q|--jq) q=$a ;; esac; prev=$a; done
    case " $* " in
      *" --json "*) if [ -n "$q" ]; then rows | jq -r "$q"; else rows; echo; fi ;;
      *) rows | jq -r '.[] | [.name, .bucket, "1m2s", "https://github.com/x"] | @tsv' ;;
    esac
    if rows | grep -q pending; then exit 8; fi
    if rows | grep -q '"fail"'; then exit 1; fi ;;
  "pr view") echo '{"number":1097,"state":"OPEN","headRefName":"test-quiet-log","title":"test: log at warn level in specs"}' ;;
  *) echo "no runs found"; exit 1 ;;
esac
