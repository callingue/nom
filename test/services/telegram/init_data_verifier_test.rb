require "minitest/autorun"
require_relative "../../../app/services/telegram/init_data_verifier"

module Telegram
  class InitDataVerifierTest < Minitest::Test
    BOT_TOKEN = "123456:test-token"
    AUTH_TIME = Time.at(1_750_000_000).utc
    INVALID_DATA = InitDataVerifier::InvalidData

    # The expected hashes were calculated independently with Python's hmac library.
    VALID_FIELDS = {
      "user" => '{"id":123456789,"first_name":"Анна + Иван"}',
      "signature" => "test-signature",
      "hash" => "8e598676cb845ea036b6b31991e8a832e918f3191c8c06d915f5ede3c2f931f0",
      "query_id" => "test-query",
      "auth_date" => AUTH_TIME.to_i.to_s
    }.freeze

    def test_returns_authenticated_user
      assert_equal({ "id" => 123456789, "first_name" => "Анна + Иван" }, verify)
    end

    def test_accepts_init_data_at_the_age_limit
      assert_equal 123456789, verify(now: AUTH_TIME + 300).fetch("id")
    end

    def test_rejects_modified_user_data
      fields = VALID_FIELDS.merge("user" => '{"id":987654321}')

      assert_raises(INVALID_DATA) { verify(fields: fields) }
    end

    def test_rejects_invalid_hashes
      [ nil, "invalid", "0" * 64 ].each do |hash|
        fields = VALID_FIELDS.merge("hash" => hash).compact

        assert_raises(INVALID_DATA) { verify(fields: fields) }
      end
    end

    def test_rejects_duplicate_fields
      init_data = URI.encode_www_form(VALID_FIELDS.to_a + [ [ "auth_date", AUTH_TIME.to_i.to_s ] ])

      assert_raises(INVALID_DATA) do
        InitDataVerifier.call(init_data: init_data, bot_token: BOT_TOKEN, now: AUTH_TIME)
      end
    end

    def test_rejects_expired_and_future_init_data
      assert_raises(INVALID_DATA) { verify(now: AUTH_TIME + 301) }
      assert_raises(INVALID_DATA) { verify(now: AUTH_TIME - 1) }
    end

    def test_rejects_invalid_tokens
      [ nil, "", " ", 123456, "123456:other-token" ].each do |token|
        assert_raises(INVALID_DATA) { verify(bot_token: token) }
      end
    end

    def test_rejects_signed_user_data_with_a_non_integer_id
      fields = VALID_FIELDS.merge(
        "user" => '{"id":"123456789"}',
        "hash" => "86eaae17ad0dfa7c2b90eec896d9ba89746813da49a31231497b4fd7d1191f71"
      )

      assert_raises(INVALID_DATA) { verify(fields: fields) }
    end

    def test_rejects_signed_user_data_with_invalid_json
      fields = VALID_FIELDS.merge(
        "user" => "{",
        "hash" => "de7009d02840a06341734c3e8b07b43d3f9ac4ad885758f915a07a0896f592a1"
      )

      assert_raises(INVALID_DATA) { verify(fields: fields) }
    end

    private

    def verify(fields: VALID_FIELDS, bot_token: BOT_TOKEN, now: AUTH_TIME + 60)
      InitDataVerifier.call(init_data: URI.encode_www_form(fields), bot_token: bot_token, now: now)
    end
  end
end
