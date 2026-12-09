require 'rake'
require 'optparse'

desc "Prune admin users who have not logged in within a per-role number of days"
task :prune_inactive_users => :environment do |_t|
  options = {:execute => false}

  option_parser = OptionParser.new
  option_parser.banner = "Usage: rake prune_inactive_users -- [--execute]"
  option_parser.on("-x", "--execute",
                   "Actually delete users (default is a dry run)") { |_|
    options[:execute] = true
  }
  # return `ARGV` with the intended arguments
  args = option_parser.order!(ARGV) {}
  option_parser.parse!(args)

  execute = options[:execute]

  prunable_users = AdminUser.prunable.order(:email)

  puts "[DRY RUN] No users will be deleted; rerun with --execute to delete" unless execute

  total = prunable_users.count
  prunable_users.each do |user|
    puts "  #{user.email} (created #{user.created_at.to_date}, " \
          "current login #{user.current_sign_in_at&.to_date || 'never'}, " \
          "last login #{user.last_sign_in_at&.to_date || 'never'})"

    # Destroy the User and Children records
    user.destroy! if execute
  end

  puts "#{execute ? 'Pruned' : 'Would prune'} #{total} user(s) in total"
end
