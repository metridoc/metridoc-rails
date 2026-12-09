require "test_helper"

class AdminUserTest < ActiveSupport::TestCase
  setup do
    @role = Security::UserRole.create!(
      name: "Thirty Day #{SecureRandom.hex(2)}",
      inactivity_threshold: 30
    )
    @no_threshold_role = Security::UserRole.create!(
      name: "Never Prune #{SecureRandom.hex(2)}"
    )
  end

  test "inactive user pruned after role-defined threshold days" do
    old = create_user(role: @role, created_at: 60.days.ago, last_login: 31.days.ago)
    recent = create_user(role: @role, created_at: 60.days.ago, last_login: 29.days.ago)
    assert AdminUser.prunable.exists?(old.id)
    assert_not AdminUser.prunable.exists?(recent.id)
  end

  test "nil-role is pruned 100 days after creation" do
    old = create_user(role: nil, created_at: 101.days.ago, last_login: 1.day.ago)
    recent = create_user(role: nil, created_at: 99.days.ago)
    assert AdminUser.prunable.exists?(old.id)
    assert_not AdminUser.prunable.exists?(recent.id)
  end

  test "nil-threshold role is never pruned" do
    u = create_user(role: @no_threshold_role, created_at: 1000.days.ago)
    assert_not AdminUser.prunable.exists?(u.id)
  end

  test "super admins are never pruned" do
    a = create_user(created_at: 1000.days.ago, super_admin: true)
    b = create_user(role: @role, created_at: 1000.days.ago, super_admin: true)
    assert_not AdminUser.prunable.exists?(a.id)
    assert_not AdminUser.prunable.exists?(b.id)
  end

  test "never logged in falls back to created_at" do
    old = create_user(role: @role, created_at: 31.days.ago)
    recent = create_user(role: @role, created_at: 29.days.ago)
    assert AdminUser.prunable.exists?(old.id)
    assert_not AdminUser.prunable.exists?(recent.id)
  end

  test "falls back to last_sign_in_at when current_sign_in_at is nil" do
    u = create_user(role: @role, created_at: 60.days.ago)
    u.update_columns(last_sign_in_at: 10.days.ago)
    assert_not AdminUser.prunable.exists?(u.id)
  end

  test "destroy removes queries and nullifies uploads" do
    u = create_user(created_at: 200.days.ago)
    Report::Query.insert_all([{ owner_id: u.id, name: "q", created_at: Time.current, updated_at: Time.current }])
    Tools::FileUploadImport.insert_all([{ uploaded_by_id: u.id, target_model: "X", uploaded_at: Time.current,
                                          created_at: Time.current, updated_at: Time.current }])
    upload_id = Tools::FileUploadImport.find_by(uploaded_by_id: u.id).id
    u.destroy!
    assert_equal 0, Report::Query.where(owner_id: u.id).count
    assert_nil Tools::FileUploadImport.find(upload_id).uploaded_by_id
  end

  private

  def create_user(
    created_at:,
    role: nil,
    last_login: nil,
    super_admin: false
  )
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
