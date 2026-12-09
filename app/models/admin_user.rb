class AdminUser < ApplicationRecord
  belongs_to :user_role, class_name: "Security::UserRole", optional: true

  # Delete related report queries if the user is deleted
  has_many :report_queries,
    class_name: "Report::Query",
    foreign_key: :owner_id,
    dependent: :destroy
  # Unlink the user from file uploads if the user is deleted
  has_many :file_uploads,
    class_name: "Tools::FileUploadImport",
    foreign_key: :uploaded_by_id,
    dependent: :nullify

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :trackable,
    :recoverable, :rememberable, :validatable

  # Regular users with no role assigned are prunable after NO_ROLE_PRUNE_DAYS
  NO_ROLE_PRUNE_DAYS = 100
  scope :prunable_without_role, -> {
    where(
      super_admin: false,
      user_role: nil,
      created_at: ...NO_ROLE_PRUNE_DAYS.days.ago
    )
  }

  # Regular users with an assigned role are prunable after the inactivity threshold even if they have never signed in
  LAST_ACTIVITY_SQL = "COALESCE(admin_users.current_sign_in_at, admin_users.last_sign_in_at, admin_users.created_at)"
  ROLE_CUTOFF_SQL = "CAST(? AS timestamp) - user_roles.inactivity_threshold * INTERVAL '1 day'"

  scope :prunable_with_role, -> {
    where(super_admin: false)
    .joins(:user_role)
    .where(user_roles: {inactivity_threshold: 1.. })
    .where("#{LAST_ACTIVITY_SQL} < #{ROLE_CUTOFF_SQL}", Time.current)
  }

  # The list of prunable users is the union of the two scopes above
  scope :prunable, -> {
    where(id: prunable_with_role)
    .or(where(id: prunable_without_role))
  }

  def to_xml(options = {})
    xml = options[:builder] ||= ::Builder::XmlMarkup.new(indent: options[:indent])
    xml.admin_user do
      xml.tag!(:id, id)
      xml.tag!(:email, email)
      xml.tag!(:created_at, created_at)
      xml.tag!(:updated_at, updated_at)
    end
  end

  def authorized?(action, subject)
    return true if self.super_admin?

    # check for edit_profile
    return true if subject == self

    return !Security::UserRole.subject_secured?(subject) if self.user_role.blank?

    return self.user_role.authorized?(action, subject)
  end

  def full_name
    self.first_name.blank? && self.last_name.blank? ? "#{self.email}" : [self.first_name, self.last_name].join(" ")
  end

  def can_edit_system_admin_attribute?(admin_user)
    return system_admin? && admin_user != self
  end

  # Don't keep the IP addresses of logins
  def current_sign_in_ip; end
  def last_sign_in_ip=(_ip); end
  def current_sign_in_ip=(_ip); end

  protected
  def password_required?
    self.encrypted_password.blank?
  end

end
