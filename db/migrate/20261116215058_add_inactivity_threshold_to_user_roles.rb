class AddInactivityThresholdToUserRoles < ActiveRecord::Migration[8.1]
  def change
    add_column :user_roles, :inactivity_threshold, :integer
  end
end
