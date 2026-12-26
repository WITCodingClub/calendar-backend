git worktree add -q --no-track -b jaspermayone/684-trigram-indexes .claude/worktrees/agent-684 origin/main
cd .claude/worktrees/agent-684
echo '# trigram index' > db/migrate/20261226090000_add_trigram_index_to_courses.rb
git add -A && git commit -qm 'feat: add trigram index to courses'
echo '# uncommitted' >> app/lib/term_code.rb
