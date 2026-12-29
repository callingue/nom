require "json"
require "openssl"
require "uri"

module Telegram
  module InitDataVerifier
    class InvalidData < StandardError; end

    MAX_AGE_SECONDS = 300

    def self.call(init_data:, bot_token:, now: Time.now)
      raise InvalidData unless init_data.is_a?(String)
      raise InvalidData unless bot_token.is_a?(String) && !bot_token.strip.empty?

      pairs = URI.decode_www_form(init_data)
      fields = pairs.to_h
      raise InvalidData unless fields.size == pairs.size

      received_hash = fields.delete("hash")
      raise InvalidData unless received_hash&.match?(/\A[0-9a-f]{64}\z/)

      check_string = fields.sort.map do |key, value|
        raise InvalidData unless key.match?(/\A[a-z_][a-z0-9_]*\z/) && !value.match?(/[\r\n]/)

        "#{key}=#{value}"
      end.join("\n")

      secret_key = OpenSSL::HMAC.digest("SHA256", "WebAppData", bot_token)
      expected_hash = OpenSSL::HMAC.hexdigest("SHA256", secret_key, check_string)
      raise InvalidData unless OpenSSL.fixed_length_secure_compare(expected_hash, received_hash)

      auth_date = Integer(fields.fetch("auth_date"), 10)
      age = now.to_i - auth_date
      raise InvalidData unless age.between?(0, MAX_AGE_SECONDS)

      user = JSON.parse(fields.fetch("user"))
      raise InvalidData unless user.is_a?(Hash) && user["id"].is_a?(Integer) && user["id"].positive?

      user
    rescue ArgumentError, KeyError, JSON::ParserError
      raise InvalidData
    end
  end
end
