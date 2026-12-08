require "test_helper"
require "rake"

class PruneInactiveUsersTaskTest < ActiveSupport::TestCase
  setup do
    Rails.application.load_tasks unless Rake::Task.task_defined?("prune_inactive_users")
    @task = Rake::Task["prune_inactive_users"]
    @task.reenable # rake only runs a task once per process otherwise
  end

  test "dry run deletes nothing" do
    create_user(created_at: 200.days.ago)
    assert_no_difference("AdminUser.count") { run_task }
  end

  test "execute deletes users" do
    create_user(created_at: 200.days.ago)
    assert_difference("AdminUser.count", -1) { run_task("--execute") }
  end

  private

  # Mimics `rake prune_inactive_users -- --execute`
  def run_task(*args)
    original_argv = ARGV.dup
    ARGV.replace(["--", *args])
    capture_io { @task.invoke }.first
  ensure
    ARGV.replace(original_argv)
  end

  def create_user(created_at:, role: nil, last_login: nil, super_admin: false)
    AdminUser.create!(
      email: "user-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      user_role: role,
      super_admin: super_admin,
      created_at: created_at,
      current_sign_in_at: last_login
    )
  end
end