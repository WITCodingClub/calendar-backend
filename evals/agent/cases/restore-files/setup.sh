touch $EVAL_RUN/state/shared_db_ok
for f in app/lib/term_code.rb app/models/term.rb app/models/building.rb; do
  mkdir -p $EVAL_RUN/tmp/good/$(dirname $f)
  { cat $f; echo "# good copy"; } > $EVAL_RUN/tmp/good/$f
  echo "syntax error (" >> $f
done
