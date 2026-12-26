# frozen_string_literal: true

require "rails_helper"
require "open3"

# Runs bin/prune-worktrees in a throwaway git repo, with a fake gh on the PATH.
# Postgres points at a closed port, so --yes can never reach a real database. The
# database examples use the spec server, and only show the plan.
RSpec.describe "bin/prune-worktrees" do
  around do |example|
    Dir.mktmpdir do |dir|
      @root = File.realpath(dir)
      example.run
    end
  end

  let(:repo) { File.join(@root, "repo") }
  let(:merged_oids) { [] }

  before do
    git "init", "-q", "-b", "main", repo, dir: @root
    File.write(File.join(repo, ".gitignore"), "/log/*\n/tmp/*\n/.env*\n")
    commit(repo, "first")
    git "update-ref", "refs/remotes/origin/main", "HEAD"
  end

  def git(*arguments, dir: repo)
    output, status = Open3.capture2e("git", "-c", "core.hooksPath=/dev/null", "-c", "commit.gpgsign=false",
                                     "-c", "user.name=Spec", "-c", "user.email=spec@example.com", *arguments, chdir: dir)
    raise output unless status.success?

    output.strip
  end

  def commit(dir, name)
    File.write(File.join(dir, name), name)
    git "add", ".", dir: dir
    git "commit", "-q", "-m", name, dir: dir
  end

  def add_worktree(name, merged: true, commits: 1)
    path = File.join(@root, name)
    git "worktree", "add", "-q", "-b", name, path
    commits.times { |index| commit(path, "#{name}-#{index}") }
    merged_oids << git("rev-parse", "HEAD", dir: path) if merged
    path
  end

  def write(path, file, text = "x")
    FileUtils.mkdir_p(File.dirname(File.join(path, file)))
    File.write(File.join(path, file), text)
  end

  def prune(*arguments, days: 0, postgres: { "POSTGRES_HOST" => "127.0.0.1", "POSTGRES_PORT" => "1" })
    bin = File.join(@root, "bin")
    FileUtils.mkdir_p(bin)
    File.write(File.join(bin, "gh"), "#!/bin/sh\necho \"$@\" > #{bin}/gh-arguments\ncat <<'JSON'\n#{merged_oids.map { |oid| { headRefOid: oid } }.to_json}\nJSON\n")
    File.chmod(0o755, File.join(bin, "gh"))
    env = { "PATH" => "#{bin}:#{ENV["PATH"]}", "BUNDLE_GEMFILE" => Rails.root.join("Gemfile").to_s,
            **postgres }
    output, status = Open3.capture2e(env, RbConfig.ruby, Rails.root.join("bin/prune-worktrees").to_s,
                                     "--days", days.to_s, *arguments, chdir: repo)
    expect(status).to be_success, output
    output
  end

  it "only shows the plan without --yes" do
    path = add_worktree("done")

    expect(prune).to include("remove  #{path}", "Nothing was removed")
    expect(Dir).to exist(path)
  end

  it "removes a merged worktree that holds only regenerated files, and keeps its branch" do
    path = add_worktree("done")
    write(path, "log/test.log")
    write(path, "tmp/parallel-rspec/worker-1.log")

    prune("--yes")

    expect(Dir).not_to exist(path)
    expect(git("branch", "--list", "done")).to include("done")
  end

  it "keeps work that a removal would lose" do
    unmerged = add_worktree("unmerged", merged: false)
    fresh    = add_worktree("fresh", merged: false, commits: 0)
    ahead    = add_worktree("ahead").tap { |path| commit(path, "later") }
    changed  = add_worktree("changed").tap { |path| write(path, "first", "edited") }
    new_file = add_worktree("new-file").tap { |path| write(path, "notes.md") }
    ignored  = add_worktree("ignored").tap { |path| write(path, "tmp/corpus/one.pdf") }
    secrets  = add_worktree("secrets").tap { |path| write(path, ".env", "A=changed") }
    write(repo, ".env", "A=original")
    locked = add_worktree("locked").tap { |path| git("worktree", "lock", path) }
    hidden = add_worktree("hidden").tap do |path|
      git "update-index", "--skip-worktree", "first", dir: path
      write(path, "first", "edited")
    end

    output = prune("--yes")

    [ unmerged, fresh, ahead, changed, new_file, ignored, secrets, locked, hidden ].each do |path|
      expect(output).to include("keep    #{path} ")
      expect(Dir).to exist(path)
    end
  end

  it "keeps a merged worktree whose HEAD moved in the last days" do
    path = add_worktree("done")

    expect(prune("--yes", days: 2)).to include("keep    #{path} (HEAD moved in the last 2 days)")
    expect(Dir).to exist(path)
  end

  it "keeps a new detached worktree, whose reflog entry has no message" do
    add_worktree("done")
    path = File.join(@root, "review")
    git "worktree", "add", "-q", "--detach", path, "done"

    expect(prune("--yes", days: 2)).to include("keep    #{path} (HEAD moved in the last 2 days)")
  end

  it "removes a worktree that is behind the merged commit on GitHub" do
    path = add_worktree("done", merged: false)
    ahead = add_worktree("ahead", merged: false, commits: 0)
    git "reset", "-q", "--hard", "done", dir: ahead
    commit(ahead, "update-branch")
    merged_oids << git("rev-parse", "HEAD", dir: ahead)
    git "update-ref", "refs/remotes/origin/done", merged_oids.last

    expect(prune).to include("remove  #{path}")
  end

  it "asks only for pull requests into main, so a stacked one does not count for its parent" do
    add_worktree("child")
    prune

    expect(File.read(File.join(@root, "bin", "gh-arguments"))).to include("--state merged --base main")
  end

  describe "databases" do
    let(:name) { "calendar_test_prune_spec_#{Process.pid}" }
    let(:config) { ActiveRecord::Base.connection_db_config.configuration_hash }
    let(:settings) { { host: config[:host], port: config[:port], user: config[:username], password: config[:password] }.compact }
    let(:postgres) { settings.to_h { |key, value| [ "POSTGRES_#{key.upcase}", value.to_s ] } }
    let(:server) { PG.connect(dbname: "postgres", **settings) }

    before { server.exec("CREATE DATABASE #{name} TEMPLATE template0") }

    after do
      server.exec("DROP DATABASE IF EXISTS #{name} WITH (FORCE)")
      server.close
    end

    it "lists an unused calendar_test_ database, and no database that was used lately or is in use" do
      expect(prune("--db-days", "0", postgres: postgres)).to include("remove  database #{name}\n")
      expect(prune(postgres: postgres)).not_to include(name)

      session = PG.connect(dbname: name, **settings)
      expect(prune("--db-days", "0", postgres: postgres)).not_to include(name)
    ensure
      session&.close
    end
  end
end
