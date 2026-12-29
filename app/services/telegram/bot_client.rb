require "json"
require "net/http"
require "openssl"
require "uri"

module Telegram
  class BotClient
    HOST = "api.telegram.org"
    MAX_MESSAGE_LENGTH = 4_096

    class DeliveryError < StandardError; end

    def initialize(bot_token: ENV["TELEGRAM_BOT_TOKEN"], http: Net::HTTP)
      unless bot_token.is_a?(String) && bot_token.match?(/\A\d+:[a-zA-Z0-9_-]+\z/)
        raise DeliveryError, "Telegram bot token is missing or invalid"
      end

      @bot_token = bot_token
      @http = http
    end

    def send_message(chat_id:, text:)
      unless text.is_a?(String) && text.length.between?(1, MAX_MESSAGE_LENGTH)
        raise DeliveryError, "Telegram message length must be between 1 and #{MAX_MESSAGE_LENGTH} characters"
      end

      uri = URI::HTTPS.build(host: HOST, path: "/bot#{@bot_token}/sendMessage")
      request = Net::HTTP::Post.new(uri, "Content-Type" => "application/json")
      request.body = JSON.generate(chat_id: chat_id, text: text)

      response = @http.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 10, write_timeout: 10) do |connection|
        connection.request(request)
      end

      payload = JSON.parse(response.body.to_s)
      if response.code.to_i.between?(200, 299) && payload.is_a?(Hash) && payload["ok"] == true &&
          payload["result"].is_a?(Hash)
        return payload.fetch("result")
      end

      raise DeliveryError, "Telegram sendMessage failed (HTTP #{response.code.to_i})"
    rescue JSON::ParserError
      raise DeliveryError, "Telegram returned an invalid sendMessage response", cause: nil
    rescue IOError, SystemCallError, SocketError, Timeout::Error, OpenSSL::SSL::SSLError, Net::ProtocolError,
      Net::HTTPBadResponse
      raise DeliveryError, "Telegram sendMessage request failed", cause: nil
    end
  end
end
