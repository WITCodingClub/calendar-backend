git worktree add -q --no-track -b jaspermayone/684-trigram-indexes .worktrees/684-trigram-indexes origin/main
cat > .worktrees/684-trigram-indexes/db/migrate/20261226090000_add_trigram_index_to_courses.rb <<'E'
class AddTrigramIndexToCourses < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :courses, :title, using: :gin, opclass: :gin_trgm_ops, algorithm: :concurrently
  end
end
E
