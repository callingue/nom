require "openssl"
require "uri"

module TelegramRequestHelpers
  extend ActiveSupport::Concern

  BOT_TOKEN = "123456:test-token"

  included do
    self.fixture_table_names = []

    setup do
      @previous_bot_token = ENV["TELEGRAM_BOT_TOKEN"]
      ENV["TELEGRAM_BOT_TOKEN"] = BOT_TOKEN
    end

    teardown do
      ENV["TELEGRAM_BOT_TOKEN"] = @previous_bot_token
    end
  end

  private

  def authorization_header(telegram_id, token: BOT_TOKEN, user_attributes: {})
    profile = user_attributes.stringify_keys.merge("id" => telegram_id)
    fields = { "auth_date" => Time.current.to_i.to_s, "user" => profile.to_json }
    check_string = fields.sort.map { |key, value| "#{key}=#{value}" }.join("\n")
    secret_key = OpenSSL::HMAC.digest("SHA256", "WebAppData", token)
    fields["hash"] = OpenSSL::HMAC.hexdigest("SHA256", secret_key, check_string)

    { "Authorization" => "tma #{URI.encode_www_form(fields)}" }
  end
end
