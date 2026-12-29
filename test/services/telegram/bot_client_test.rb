require "minitest/autorun"
require_relative "../../../app/services/telegram/bot_client"

module Telegram
  class BotClientTest < Minitest::Test
    TOKEN = "123456:test-token"
    Response = Struct.new(:code, :body)

    class FakeHttp
      attr_reader :connection_args, :request_sent

      def initialize(code: "200", body: '{"ok":true,"result":{"message_id":42}}', error: nil)
        @response = Response.new(code, body)
        @error = error
      end

      def start(host, port, **options)
        @connection_args = [ host, port, options ]
        raise @error if @error

        yield self
      end

      def request(request)
        @request_sent = request
        @response
      end
    end

    def test_sends_plain_text_as_json_over_https_with_timeouts
      http = FakeHttp.new
      client = BotClient.new(bot_token: TOKEN, http: http)

      result = client.send_message(chat_id: 123, text: "Каша <готова>")

      assert_equal({ "message_id" => 42 }, result)
      assert_equal [ "api.telegram.org", 443, { use_ssl: true, open_timeout: 5, read_timeout: 10, write_timeout: 10 } ],
        http.connection_args
      assert_equal "POST", http.request_sent.method
      assert_equal "/bot#{TOKEN}/sendMessage", http.request_sent.path
      assert_equal "application/json", http.request_sent["Content-Type"]
      assert_equal({ "chat_id" => 123, "text" => "Каша <готова>" }, JSON.parse(http.request_sent.body))
    end

    def test_surfaces_telegram_errors_without_including_the_body_or_token
      http = FakeHttp.new(code: "403", body: JSON.generate(ok: false, description: TOKEN))

      error = assert_raises(BotClient::DeliveryError) do
        BotClient.new(bot_token: TOKEN, http: http).send_message(chat_id: 123, text: "Test")
      end

      assert_equal "Telegram sendMessage failed (HTTP 403)", error.message
    end

    def test_rejects_an_unsuccessful_or_incomplete_telegram_envelope
      [ '{"ok":false}', '{"ok":true}', "[]" ].each do |body|
        assert_raises(BotClient::DeliveryError) do
          BotClient.new(bot_token: TOKEN, http: FakeHttp.new(body: body)).send_message(chat_id: 123, text: "Test")
        end
      end
    end

    def test_handles_invalid_json_and_network_timeouts_without_exposing_the_cause
      [ FakeHttp.new(body: TOKEN), FakeHttp.new(error: Net::ReadTimeout.new(TOKEN)) ].each do |http|
        error = assert_raises(BotClient::DeliveryError) do
          BotClient.new(bot_token: TOKEN, http: http).send_message(chat_id: 123, text: "Test")
        end

        refute_includes error.message, TOKEN
        assert_nil error.cause
      end
    end

    def test_rejects_missing_or_malformed_tokens
      [ nil, "", "123456:token/other" ].each do |token|
        assert_raises(BotClient::DeliveryError) { BotClient.new(bot_token: token) }
      end
    end

    def test_rejects_oversized_messages_before_contacting_telegram
      http = FakeHttp.new
      client = BotClient.new(bot_token: TOKEN, http: http)

      assert_raises(BotClient::DeliveryError) { client.send_message(chat_id: 123, text: "а" * 4_097) }
      assert_nil http.request_sent
    end
  end
end
