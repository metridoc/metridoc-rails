require "test_helper"

class Security::UserRoleTest < ActiveSupport::TestCase
  setup do
    @role = Security::UserRole.new(name: "Test Role")
  end

  test "inactivity_threshold may be blank, meaning users in the role are never pruned" do
    @role.inactivity_threshold = nil
    assert @role.valid?

    # An empty form field is cast to nil
    @role.inactivity_threshold = ""
    assert @role.valid?
    assert_nil @role.inactivity_threshold
  end

  test "inactivity_threshold accepts positive whole numbers" do
    [1, 30, 365, "90"].each do |value|
      @role.inactivity_threshold = value
      assert @role.valid?, "expected #{value.inspect} to be valid"
    end
  end

  test "inactivity_threshold rejects zero and negative numbers" do
    [0, -1, "-30"].each do |value|
      @role.inactivity_threshold = value
      assert_not @role.valid?, "expected #{value.inspect} to be invalid"
      assert_includes @role.errors[:inactivity_threshold], "must be greater than 0"
    end
  end

  test "inactivity_threshold rejects decimals and non-numeric input" do
    ["1.5", "abc"].each do |value|
      @role.inactivity_threshold = value
      assert_not @role.valid?, "expected #{value.inspect} to be invalid"
      assert @role.errors[:inactivity_threshold].any?
    end
  end
end
