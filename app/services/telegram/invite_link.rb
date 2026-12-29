require "uri"

module Telegram
  module InviteLink
    def self.call(invite_code:)
      bot_username = ENV["TELEGRAM_BOT_USERNAME"].to_s.delete_prefix("@")
      app_short_name = ENV["TELEGRAM_MINI_APP_SHORT_NAME"].presence
      return unless bot_username.match?(/\A[a-zA-Z0-9_]+\z/)
      return if app_short_name && !app_short_name.match?(/\A[a-zA-Z0-9_]+\z/)

      path = "/#{[ bot_username, app_short_name ].compact.join("/")}"
      URI::HTTPS.build(host: "t.me", path: path, query: URI.encode_www_form(startapp: invite_code)).to_s
    end
  end
end
