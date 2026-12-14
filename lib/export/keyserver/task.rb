module Export
  class Keyserver::Task < Task

    def self.token_provider(config)
      @token_provider ||= Keyserver::TokenProvider.new(
        base_url: config["keyreporter_url"],
        endpoint: config["token_endpoint"],
        lifetime: config.fetch("token_lifetime", 3600),
        scope: config.fetch("token_scope", [])
      )
    end

    def access_token
      self.class.token_provider(task_config).token
    end

    def request_headers
      {
        "Authorization" => "Bearer #{access_token}",
        "Accept" => "application/json",
        "Content-Type" => "application/json"
      }
    end

    def parameters
      @parameters ||= task_config["parameters"]
    end

    def endpoint
      @endpoint ||= task_config["keyreporter_url"] + task_config["report_path"]
    end

    def get_reports
      report_name = task_config["report_name"]
      return nil unless report_name
      ::Keyserver::Report.where(name: report_name, imported_at: nil).pluck(:ident)
    end

    def mark_reports_exported
      return if @exported_reports.blank?
      ::Keyserver::Report
        .where(ident: @exported_reports)
        .update_all(exported_at: Time.current)
    end

    def refresh_and_fetch_response(api_endpoint)
      self.class.token_provider(task_config).invalidate!
      fetch_response(api_endpoint: api_endpoint, retry_call: false)
    end

    def fetch_response(api_endpoint: endpoint, retry_call: true)
      connection = Faraday.new do |f|
        f.options.timeout = 10
        f.options.open_timeout = 10
      end

      response = connection.get(api_endpoint, parameters, request_headers)
      return JSON.parse(response.body) if response.success?

      case response.status
      when 401, 419
        raise "Authentication failed: #{response.status}" unless retry_call
        log "#{response.status}: refreshing token and retrying"
        refresh_and_fetch_response(api_endpoint)
      when 403 then raise "Access denied: #{api_endpoint}"
      when 404 then raise "Invalid endpoint: #{api_endpoint}"
      else raise "Unexpected response #{response.status} from #{api_endpoint}"
      end
    end

    def connect
      reports = get_reports

      @document = []
      @exported_reports = []

      # Non-report exports (computers, products, report list) should never be empty
      if reports.nil?
        @document = fetch_response
        raise "Empty response from #{endpoint}" if @document.blank?
        return
      end

      return log("No reports found") if reports.blank?

      reports.each do |report_id|
        report_endpoint = endpoint % {report_id: report_id}
        data = fetch_response(api_endpoint: report_endpoint)

        @document += data
        @exported_reports << report_id
      end
    end

    # Write the header of the CSV file
    def write_column_headers
      # Extract the list of headers the document
      # This gets all the keys of each record and then builds a unique list
      @headers = @document.map(&:keys).inject(&:|)

      # Create a new CSV file and write the headers
      CSV.open(csv_file_path, 'w') do |csv|
        csv << @headers.map{|v| column_mappings[v] || v}
      end
    end

    # Write the data in batches to file
    def write_batch_data
      # Open the CSV file to append to it
      CSV.open(csv_file_path, 'a', headers: @headers) do |csv|

        # Loop through each entry of the return document
        @document.each do |h|
          # Add to the csv, maintaining the same order as the header
          csv << @headers.map{|header| h.fetch(header, nil)}
        end
      end
    end

    def execute
      log_job_execution_step

      FileUtils.mkdir_p task_config["export_folder"]
      connect

      # Write a blank file if a report export is successful but empty
      if @document.blank?
        File.write(csv_file_path, "")
      else
        write_column_headers
        write_batch_data
      end

      mark_reports_exported

      # Mark the Step as successful
      log_job_execution_step.set_status!("successful")
      true

    rescue => ex
      # In case of an error, mark the job as unsuccessful
      log_exception(ex)
      log_job_execution_step.set_status!("failed")
      false
    end # End Execution
  end
end
