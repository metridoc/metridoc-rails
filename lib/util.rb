module Util
  class << self

    # Parse a list of load sequences such as "1,2,3", "4-10" or "1-3,7"
    # into a sorted array of unique integers.
    def parse_steps(value)
      value.to_s.split(",").map(&:strip).reject(&:empty?).flat_map { |part|
        if part.include?("-")
          first, last = part.split("-", 2).map { |n| Integer(n.strip) }
          raise ArgumentError, "Invalid step range '#{part}'" if first > last
          (first..last).to_a
        else
          [Integer(part)]
        end
      }.uniq.sort
    rescue ArgumentError, TypeError => e
      raise ArgumentError, "Invalid --steps value '#{value}': #{e.message}"
    end

    # Resolve the --single_step / --steps rake options into a list of sequences
    # Returns nil when neither is given, meaning run every step
    def selected_steps(options)
      if options[:single_step].present? && options[:steps].present?
        raise ArgumentError, "Use either --single_step or --steps, not both"
      end

      return [Integer(options[:single_step])] if options[:single_step].present?
      return parse_steps(options[:steps]) if options[:steps].present?
      nil
    end

    def valid_integer?(v)
      return v.blank? || v.match(/\A[+-]?\d+\z/).present?
    end

    def valid_datetime?(v)
      return true if v.blank?
      return true if Chronic.parse(v).present?
      return DateTime.parse(v).present?
      rescue ArgumentError
        return false
    end

    def parse_datetime(v)
      d = Chronic.parse(v)
      return d if d.present?
      return DateTime.parse(v)
    rescue
      return nil
    end

    def convert_to_utf8(file_path)
      FileUtils.cp(file_path, "#{file_path}.original")
      file_name = File.basename(file_path, File.extname(file_path))
      temp_file = Tempfile.new(file_name)
      `iconv -f iso-8859-1 -t utf-8 #{file_path} > #{temp_file.path}`
      FileUtils.mv(temp_file.path, file_path)
    ensure
      temp_file.close
    end

    def column_to_attribute(column)
      # CSV represents an unquoted, zero-length field as nil rather than "" -
      # a blank/unnamed header column (e.g. a raw index column) hits this.
      column.to_s.underscore.gsub(/\(.+\)/, '').gsub(/[^\dA-Za-z]+/, ' ').strip.gsub(/[\s\_]+/, '_').downcase
    end

  end
end
