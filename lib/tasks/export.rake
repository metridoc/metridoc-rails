require 'rake'
require 'optparse'

desc "Export Data"
task :export => :environment do |_t, args|
  parameters = [
    ["c", "config_folder", "Required Configuration Folder"],
    ["t", "test_mode", "Optional Test mode true/false"],
    ["s", "single_step", "Optional Single Step to run"],
    ["S", "steps", "Optional list of steps to run, e.g. 1,2,3 or 4-10 or 1-3,7"],
    ["f", "from_date", "From Date: Optional for Database Connections"],
    ["o", "to_date", "To Date: Optional for Database Connections"]
  ]

  options = {}

  option_parser = OptionParser.new
  option_parser.banner = "Usage: rake export -- --options"
  parameters.each do |short, long, description|
    option_parser.on("-#{short} value", "--#{long} value", description) { |parameter_value|
      options[long.to_sym] = parameter_value
    }
  end
  # return `ARGV` with the intended arguments
  args = option_parser.order!(ARGV) {}
  option_parser.parse!(args)

  m = Export::Export.new(options)
  exit m.execute(Util.selected_steps(options)) ? 0 : 1
end
