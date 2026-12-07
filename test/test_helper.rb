require "open3"
require "pathname"
require "shellwords"
require "tmpdir"

require "test/unit"

TOP_SRC_PATH = Pathname(__dir__).parent
EXE_PATH = TOP_SRC_PATH / "exe"

ENV["PATH"] = [
  EXE_PATH,
  TOP_SRC_PATH / "test/bin",
  *ENV["PATH"].split(File::PATH_SEPARATOR),
].map(&:to_s).join(File::PATH_SEPARATOR)

class RunCommandError < StandardError
end

class GitCococoTestCase < Test::Unit::TestCase
end

class UnitTestCase < GitCococoTestCase
  private

  COMMAND_PATH = EXE_PATH / "git-cococo"

  def test_method_name
    return self.class.name[/(?<=::).*\z/]
  end
end

class IntegrationTestCase < GitCococoTestCase
  private

  def prepare_working_path
    @original_current_path = Pathname(Dir.pwd)
    @working_path = Pathname(Dir.mktmpdir)
    Dir.chdir(@working_path)
  end

  def destroy_working_path
    Dir.chdir(@original_current_path)
    @working_path.rmtree
  end

  def init_repository
    @repository_path = Pathname(".")
    run_git(*%w[init --quiet])
  end

  # Use git command directly instead of ruby-git gem, because git gem 6.0.0
  # or later does not support git older than 2.43.0.
  def run_git(*arguments)
    stdout, status = *Open3.capture2("git", "-C", @repository_path.to_s, *arguments)
    raise RunCommandError, "failure: git #{arguments.inspect}" if !status.success?

    return stdout
  end

  def commit_count
    return Integer(run_git(*%w[rev-list --count HEAD]))
  end

  def last_commit_message
    return run_git(*%w[log -1 --pretty=format:%B]).chomp
  end

  def assert_untracked_files(expected_path_ary)
    expected_path_ary = expected_path_ary.map(&:to_s)
    untracked_paths = run_git(*%w[ls-files -z --others --exclude-standard]).split("\0")
    assert_equal(expected_path_ary, untracked_paths.sort)

    # We must write sorted expected paths.
    assert_equal(expected_path_ary.sort.uniq, expected_path_ary)
  end

  def run_command(*command)
    if !system(*command)
      raise RunCommandError, "failure: #{command.inspect}"
    end
  end
end
