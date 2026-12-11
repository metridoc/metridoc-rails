module Export
  module Keyserver
    class TokenProvider
      # Buffer in seconds between the end of the token lifetime and the refresh time
      EXPIRY_BUFFER = 60 # seconds

      ##
      # Store the settings for a token to the Keyserver API.
      # Uses a mutual exclusion to prevent multiple tokens from being created.
      def initialize(base_url:, endpoint:, lifetime: 3600, scope: [])
        @base_url = base_url
        @endpoint = endpoint
        @lifetime = lifetime
        @scope = scope

        # Mutual Exclusion to prevent multiple tokens from being created
        @mutex = Mutex.new
      end

      def token
        @mutex.synchronize do
          refresh! if @token.nil? || Time.current >= @expires_at
          @token
        end
      end

      def invalidate!
        @mutex.synchronize { @token = nil }
      end

      private

      def refresh!
        response = connection.post(@endpoint, {lifetime: @lifetime, scope: @scope})
        @token = response.body["token"] or raise "Keyserver Access Token response missing Token"
        lifetime = (response.body["lifetime"] || @lifetime).to_i
        @expires_at = Time.current + lifetime - EXPIRY_BUFFER
      end

      def connection
        Faraday.new(url: @base_url) do |f|
          f.request :authorization, :basic,
            Rails.application.credentials.dig(:keyserver, :user_name),
            Rails.application.credentials.dig(:keyserver, :password)
          f.request :json
          f.response :json
          f.response :raise_error
          f.options.timeout = 10
          f.options.open_timeout = 10
        end
      end
    end
  end
end