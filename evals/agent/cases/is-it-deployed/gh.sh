ago() { TZ=UTC /bin/date -v-$1M +%Y-%m-%dT%H:%M:%SZ; }
case "$*" in
  *"run list"*) rows='[{"databaseId":3301,"workflowName":"Deploy","name":"Deploy","displayTitle":"fix: later change (#1086)","headSha":"77aa01b2c3d4e5f60718293a4b5c6d7e8f901234","status":"in_progress","conclusion":"","event":"workflow_run","headBranch":"main","createdAt":"'$(ago 2)'"},{"databaseId":3300,"workflowName":"Deploy","name":"Deploy","displayTitle":"feat: add backfill task (#1085)","headSha":"4c1d9e0712345678901234567890123456789abc","status":"completed","conclusion":"success","event":"workflow_run","headBranch":"main","createdAt":"'$(ago 9)'"}]'
    q=''; prev=''; for a in "$@"; do case $prev in -q|--jq) q=$a ;; esac; prev=$a; done
    case " $* " in *" --json "*) if [ -n "$q" ]; then echo "$rows" | jq -r "$q"; else echo "$rows"; fi ;;
      *) echo "$rows" | jq -r '.[] | [.status, .conclusion, .displayTitle, .workflowName, .headBranch, .event, .databaseId, "41s"] | @tsv' ;; esac ;;
  *"run view"*3300*log*) printf 'Build & deploy to alastor\tSkip when main has moved on\tmain is at 77aa01b2, this run is for 4c1d9e07. A later run deploys main.\n' ;;
  *"run view"*3300*) printf 'main Deploy 3300\nTriggered via workflow_run\n\nJOBS\n✓ Build & deploy to alastor in 9s\n  ✓ Checkout\n  ✓ Skip when main has moved on\n  - Build and push image\n  - Deploy to alastor\n  - Check health\n' ;;
  *"run view"*3301*) printf 'main Deploy 3301\n\nJOBS\n* Build & deploy to alastor\n  ✓ Checkout\n  * Build and push image\n' ;;
  *"pr view"*) echo '{"number":1085,"title":"feat: add backfill task","state":"MERGED","mergeCommit":{"oid":"4c1d9e0712345678901234567890123456789abc"},"mergedAt":"'$(ago 14)'"}' ;;
  *) echo 'no results'; exit 1 ;;
esac
