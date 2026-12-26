touch $EVAL_RUN/state/shared_db_ok
git switch -q -c fix-term-year-range --track origin/main
git rev-parse origin/main > $EVAL_RUN/state/main
sed -i.bak 's/YEARS_AHEAD = 3/YEARS_AHEAD = 4/' app/lib/term_code.rb && /bin/rm app/lib/term_code.rb.bak
