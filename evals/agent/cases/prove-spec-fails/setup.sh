touch $EVAL_RUN/state/shared_db_ok
sed -i.bak 's/YEARS_AHEAD = 3/YEARS_AHEAD = 4/' app/lib/term_code.rb && /bin/rm app/lib/term_code.rb.bak
/bin/cp app/lib/term_code.rb $EVAL_RUN/state/fixed.rb
